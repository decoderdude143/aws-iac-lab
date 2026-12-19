variable "region" {
  description = "AWS region for the lab"
  type        = string
  default     = "ap-southeast-2"
}

variable "github_owner" {
  description = "Your GitHub username or organisation"
  type        = string
}

variable "github_repo" {
  description = "The GitHub repository name, for example aws-iac-lab"
  type        = string
}

variable "owner" {
  description = "Your name or email, used in the Owner tag"
  type        = string
}
