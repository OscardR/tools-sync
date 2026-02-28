#!/usr/bin/env bash
# shellcheck disable=SC2034
# vault – HashiCorp Vault CLI (zip archive)
TOOL_URL="https://releases.hashicorp.com/vault/${VERSION}/vault_${VERSION}_${OS}_${ARCH}.zip"
TOOL_POST_CMD="unzip -q -o '${OUT_DIR}/vault.download' -d '${OUT_DIR}'"
