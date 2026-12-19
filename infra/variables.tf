variable "region" {
  description = "AWS region"
  type        = string
  default     = "ap-southeast-2"
}

variable "owner" {
  description = "Owner tag value"
  type        = string
  default     = "aws-iac-lab"
}

variable "vpc_cidr" {
  description = "CIDR range for the lab VPC"
  type        = string
  default     = "10.20.0.0/16"
}

variable "instance_type" {
  description = "EC2 instance size (Graviton, cheap)"
  type        = string
  default     = "t4g.micro"
}
