#!/usr/bin/env bash
# shellcheck disable=SC2034
# crane – from google/go-containerregistry releases (capitalised OS, x86_64)
_os="$(echo "${OS}" | sed 's/linux/Linux/;s/darwin/Darwin/')"
_arch="${ARCH}"; [[ "${ARCH}" == "amd64" ]] && _arch="x86_64"
TOOL_URL="https://github.com/google/go-containerregistry/releases/download/v${VERSION}/go-containerregistry_${_os}_${_arch}.tar.gz"
TOOL_POST_CMD="tar -xzf '${OUT_DIR}/crane.download' -C '${OUT_DIR}' crane"
