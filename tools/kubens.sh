#!/usr/bin/env bash
# shellcheck disable=SC2034
# kubens – from kubectx GitHub releases (uses x86_64 instead of amd64)
_arch="${ARCH}"; [[ "${ARCH}" == "amd64" ]] && _arch="x86_64"
TOOL_URL="https://github.com/ahmetb/kubectx/releases/download/v${VERSION}/kubens_v${VERSION}_${OS}_${_arch}.tar.gz"
TOOL_POST_CMD="tar -xzf '${OUT_DIR}/kubens.download' -C '${OUT_DIR}' kubens"
