#!/usr/bin/env bash
# shellcheck disable=SC2034
# helm – from official Helm release server (nested tar.gz)
TOOL_URL="https://get.helm.sh/helm-v${VERSION}-${OS}-${ARCH}.tar.gz"
TOOL_POST_CMD="tar -xzf '${OUT_DIR}/helm.download' -C '${OUT_DIR}' --strip-components=1 '${OS}-${ARCH}/helm'"
