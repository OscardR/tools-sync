#!/usr/bin/env bash
# shellcheck disable=SC2034
# medusa – Vault management tool from jonasvinther/medusa (capitalised OS, x86_64)
_os="$(echo "${OS}" | sed 's/^l/L/;s/^d/D/')"
_arch="${ARCH}"; [[ "${ARCH}" == "amd64" ]] && _arch="x86_64"
TOOL_URL="https://github.com/jonasvinther/medusa/releases/download/v${VERSION}/medusa_${_os}_${_arch}.tar.gz"
TOOL_POST_CMD="tar -xzf '${OUT_DIR}/medusa.download' -C '${OUT_DIR}'"
