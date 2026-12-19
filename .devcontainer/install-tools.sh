#!/usr/bin/env bash
# Installs the security scanners inside the codespace (not on your computer).
set -euo pipefail

echo "Installing Checkov..."
pip install --quiet --user checkov
grep -q '.local/bin' "$HOME/.bashrc" || echo 'export PATH="$HOME/.local/bin:$PATH"' >> "$HOME/.bashrc"
export PATH="$HOME/.local/bin:$PATH"

echo "Installing Trivy..."
curl -sfL https://raw.githubusercontent.com/aquasecurity/trivy/main/contrib/install.sh \
  | sudo sh -s -- -b /usr/local/bin

echo "Installing Conftest..."
CONFTEST_VERSION="0.56.0"
curl -sfL "https://github.com/open-policy-agent/conftest/releases/download/v${CONFTEST_VERSION}/conftest_${CONFTEST_VERSION}_Linux_x86_64.tar.gz" \
  | sudo tar -xz -C /usr/local/bin conftest

echo
terraform -version | head -1
checkov --version
trivy --version | head -1
conftest --version
echo "All tools ready."
