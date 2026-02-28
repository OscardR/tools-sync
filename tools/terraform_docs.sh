#!/usr/bin/env bash
# shellcheck disable=SC2034
# terraform-docs – from terraform-docs GitHub releases
TOOL_URL="https://github.com/terraform-docs/terraform-docs/releases/download/v${VERSION}/terraform-docs-v${VERSION}-${OS}-${ARCH}.tar.gz"
TOOL_BINARY="terraform-docs"
TOOL_POST_CMD="tar -xzf '${OUT_DIR}/terraform-docs.download' -C '${OUT_DIR}' terraform-docs"
