#!/usr/bin/env bash
# Run inside AWS CloudShell (in the AWS console, already signed in).
# Installs Terraform into your CloudShell home folder only.
set -euo pipefail
TF_VERSION="1.10.5"
case "$(uname -m)" in aarch64) ARCH=arm64 ;; *) ARCH=amd64 ;; esac
mkdir -p "$HOME/bin"
cd /tmp
curl -sfLo terraform.zip "https://releases.hashicorp.com/terraform/${TF_VERSION}/terraform_${TF_VERSION}_linux_${ARCH}.zip"
unzip -o -q terraform.zip -d "$HOME/bin"
rm -f terraform.zip
grep -q 'HOME/bin' "$HOME/.bashrc" || echo 'export PATH="$HOME/bin:$PATH"' >> "$HOME/.bashrc"
export PATH="$HOME/bin:$PATH"
terraform -version | head -1
aws sts get-caller-identity
