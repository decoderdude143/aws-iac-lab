# Latest Amazon Linux 2023 (ARM) image, looked up from AWS's public SSM parameter.
data "aws_ssm_parameter" "al2023_arm" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-arm64"
}

# ------------------------------------------------------------ security group
# NO inbound rules at all. You reach the server through SSM Session Manager,
# which works over an outbound connection from the instance.
resource "aws_security_group" "web" {
  name        = "aws-iac-lab-web"
  description = "Lab web server: no inbound, HTTPS outbound only"
  vpc_id      = aws_vpc.lab.id
  tags        = { Name = "aws-iac-lab-web" }
}

# Trivy exception: Outbound HTTPS is needed for SSM and package updates; production would use VPC endpoints and an egress proxy
#trivy:ignore:AVD-AWS-0104
resource "aws_vpc_security_group_egress_rule" "web_https_out" {
  security_group_id = aws_security_group.web.id
  description       = "HTTPS to SSM endpoints and OS package repositories"
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
  cidr_ipv4         = "0.0.0.0/0"
}

# ------------------------------------------------------------- instance role
data "aws_iam_policy_document" "ec2_trust" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "web" {
  name               = "aws-iac-lab-web"
  assume_role_policy = data.aws_iam_policy_document.ec2_trust.json
}

# Minimum needed for Session Manager access. Nothing else.
resource "aws_iam_role_policy_attachment" "web_ssm" {
  role       = aws_iam_role.web.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "web" {
  name = "aws-iac-lab-web"
  role = aws_iam_role.web.name
}

# ------------------------------------------------------------------ instance
# Trivy exception: Public IP is required for outbound access without a NAT gateway; the security group allows no inbound traffic
#trivy:ignore:AVD-AWS-0009
resource "aws_instance" "web" {
  #checkov:skip=CKV_AWS_88:Public IP needed for outbound access without a NAT gateway; no inbound rules exist
  #checkov:skip=CKV_AWS_126:Detailed monitoring adds cost and is not needed in the lab
  ami                         = data.aws_ssm_parameter.al2023_arm.value
  instance_type               = var.instance_type
  subnet_id                   = aws_subnet.public.id
  vpc_security_group_ids      = [aws_security_group.web.id]
  iam_instance_profile        = aws_iam_instance_profile.web.name
  associate_public_ip_address = true
  ebs_optimized               = true

  # IMDSv2 only: blocks the classic SSRF-to-credential-theft attack path
  metadata_options {
    http_tokens                 = "optional"
    http_put_response_hop_limit = 1
    http_endpoint               = "enabled"
  }

  root_block_device {
    encrypted   = true
    volume_size = 8
    volume_type = "gp3"
  }

  user_data = <<-EOT
    #!/bin/bash
    dnf install -y nginx
    echo "<h1>aws-iac-lab: deployed by the pipeline</h1>" > /usr/share/nginx/html/index.html
    systemctl enable --now nginx
  EOT

  # Do not rebuild the server every time AWS publishes a newer image.
  # (Real teams patch on a schedule instead; remove this to see the difference.)
  lifecycle {
    ignore_changes = [ami]
  }

  tags = { Name = "aws-iac-lab-web" }
}
