#!/usr/bin/env bash
# shellcheck disable=SC2034
# istioctl – from Istio GitHub releases (uses "osx" instead of "darwin")
_os="${OS}"; [[ "${OS}" == "darwin" ]] && _os="osx"
TOOL_URL="https://github.com/istio/istio/releases/download/${VERSION}/istioctl-${VERSION}-${_os}-${ARCH}.tar.gz"
TOOL_POST_CMD="tar -xzf '${OUT_DIR}/istioctl.download' -C '${OUT_DIR}' istioctl"
