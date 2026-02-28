#!/usr/bin/env bash
# shellcheck disable=SC2034
# helm-docs – from norwoodj/helm-docs GitHub releases (capitalised OS, x86_64)
_os="$(echo "${OS}" | sed 's/linux/Linux/;s/darwin/Darwin/')"
_arch="${ARCH}"; [[ "${ARCH}" == "amd64" ]] && _arch="x86_64"
TOOL_URL="https://github.com/norwoodj/helm-docs/releases/download/v${VERSION}/helm-docs_${VERSION}_${_os}_${_arch}.tar.gz"
TOOL_BINARY="helm-docs"
TOOL_POST_CMD="tar -xzf '${OUT_DIR}/helm-docs.download' -C '${OUT_DIR}' helm-docs"
