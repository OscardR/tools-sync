#!/usr/bin/env bash
# shellcheck disable=SC2034
# terraform – HashiCorp Terraform (zip archive)
TOOL_URL="https://releases.hashicorp.com/terraform/${VERSION}/terraform_${VERSION}_${OS}_${ARCH}.zip"
TOOL_POST_CMD="unzip -q -o '${OUT_DIR}/terraform.download' -d '${OUT_DIR}'"
