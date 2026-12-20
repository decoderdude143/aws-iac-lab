# ------------------------------------------------------------------------ VPC
resource "aws_vpc" "lab" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true
  tags                 = { Name = "aws-iac-lab-vpc" }
}

data "aws_availability_zones" "available" {
  state = "available"

  filter {
    name   = "zone-id"
    values = ["apse2-az1", "apse2-az2", "apse2-az3"]
  }
}

# One public subnet. Real environments put servers in private subnets behind a
# load balancer and a NAT gateway; that costs around USD 35+ a month, so the lab
# uses a public subnet with NO inbound rules instead (see compute.tf).
resource "aws_subnet" "public" {
  vpc_id                  = aws_vpc.lab.id
  cidr_block              = cidrsubnet(var.vpc_cidr, 8, 1) # 10.20.1.0/24
  availability_zone       = data.aws_availability_zones.available.names[0]
  map_public_ip_on_launch = false # public IPs are assigned explicitly, never by default
  tags                    = { Name = "aws-iac-lab-public-a" }
}

resource "aws_internet_gateway" "lab" {
  vpc_id = aws_vpc.lab.id
  tags   = { Name = "aws-iac-lab-igw" }
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.lab.id
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.lab.id
  }
  tags = { Name = "aws-iac-lab-public-rt" }
}

resource "aws_route_table_association" "public" {
  subnet_id      = aws_subnet.public.id
  route_table_id = aws_route_table.public.id
}

# Take control of the VPC's default security group and strip all its rules,
# so nothing can accidentally use it.
resource "aws_default_security_group" "lab" {
  vpc_id = aws_vpc.lab.id
  tags   = { Name = "aws-iac-lab-default-sg-locked" }
}

# -------------------------------------------------------------- VPC flow logs
# Records every accepted and rejected connection. This is your network
# visibility for detection and investigation.
resource "aws_cloudwatch_log_group" "flow_logs" {
  #checkov:skip=CKV_AWS_158:Lab uses the AWS managed key to avoid KMS costs; use a customer managed key in production
  #checkov:skip=CKV_AWS_338:Lab keeps logs for 30 days to control cost; production usually needs 1 year or more
  name              = "/aws-iac-lab/vpc-flow-logs"
  retention_in_days = 30
}

data "aws_iam_policy_document" "flow_logs_trust" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["vpc-flow-logs.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "flow_logs" {
  name               = "aws-iac-lab-flow-logs"
  assume_role_policy = data.aws_iam_policy_document.flow_logs_trust.json
}

data "aws_iam_policy_document" "flow_logs_write" {
  statement {
    actions = [
      "logs:CreateLogStream",
      "logs:PutLogEvents",
      "logs:DescribeLogStreams",
    ]
    resources = ["${aws_cloudwatch_log_group.flow_logs.arn}:*"]
  }
}

resource "aws_iam_role_policy" "flow_logs" {
  name   = "write-flow-logs"
  role   = aws_iam_role.flow_logs.id
  policy = data.aws_iam_policy_document.flow_logs_write.json
}

resource "aws_flow_log" "lab" {
  vpc_id          = aws_vpc.lab.id
  traffic_type    = "ALL"
  iam_role_arn    = aws_iam_role.flow_logs.arn
  log_destination = aws_cloudwatch_log_group.flow_logs.arn
}
