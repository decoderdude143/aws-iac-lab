# Custom organisation rules, evaluated by Conftest (Open Policy Agent)
# against the JSON version of the Terraform plan:
#   terraform show -json tfplan > plan.json
#   conftest test plan.json --policy policies/
#
# "deny" rules fail the pipeline. "warn" rules only print a warning.

package main

import rego.v1

# Resources that must carry the organisation's mandatory tags
taggable := {
	"aws_instance",
	"aws_s3_bucket",
	"aws_vpc",
	"aws_subnet",
	"aws_security_group",
	"aws_iam_role",
}

required_tags := {"Owner", "Environment", "CostCentre", "Project"}

admin_ports := {22, 3389}

allowed_instance_types := {"t4g.micro", "t4g.small", "t3.micro"}

# Changes that create or modify something (ignore deletes and no-ops)
changing contains rc if {
	some rc in input.resource_changes
	some action in rc.change.actions
	action in {"create", "update"}
}

tags_of(after) := after.tags_all if is_object(after.tags_all)

else := {}

# ---------------------------------------------------------------- rule 1: tags
deny contains msg if {
	some rc in changing
	rc.type in taggable
	present := {k | some k, _ in tags_of(rc.change.after)}
	missing := required_tags - present
	count(missing) > 0
	msg := sprintf("TAGS: %s is missing required tags %v", [rc.address, missing])
}

# ------------------------------------- rule 2: no admin ports open to the world
deny contains msg if {
	some rc in changing
	rc.type == "aws_vpc_security_group_ingress_rule"
	rc.change.after.cidr_ipv4 == "0.0.0.0/0"
	some port in admin_ports
	rc.change.after.from_port <= port
	port <= rc.change.after.to_port
	msg := sprintf("NETWORK: %s opens admin port %d to the internet", [rc.address, port])
}

deny contains msg if {
	some rc in changing
	rc.type == "aws_vpc_security_group_ingress_rule"
	rc.change.after.cidr_ipv4 == "0.0.0.0/0"
	rc.change.after.ip_protocol == "-1"
	msg := sprintf("NETWORK: %s opens ALL ports to the internet", [rc.address])
}

# Same check for the older inline "ingress" blocks inside aws_security_group
deny contains msg if {
	some rc in changing
	rc.type == "aws_security_group"
	some rule in rc.change.after.ingress
	"0.0.0.0/0" in rule.cidr_blocks
	some port in admin_ports
	rule.from_port <= port
	port <= rule.to_port
	msg := sprintf("NETWORK: %s has an inline rule opening port %d to the internet", [rc.address, port])
}

# ------------------------------------------- rule 3: IMDSv2 must be enforced
deny contains msg if {
	some rc in changing
	rc.type == "aws_instance"
	some opts in rc.change.after.metadata_options
	opts.http_tokens != "required"
	msg := sprintf("COMPUTE: %s must require IMDSv2 (http_tokens = \"required\")", [rc.address])
}

# ------------------------------------- rule 4 (warning only): approved sizes
warn contains msg if {
	some rc in changing
	rc.type == "aws_instance"
	not rc.change.after.instance_type in allowed_instance_types
	msg := sprintf("COST: %s uses %s, which is not on the approved list %v", [rc.address, rc.change.after.instance_type, allowed_instance_types])
}
