#!/usr/bin/env bash
# shellcheck disable=SC2034
# jq – direct binary from jqlang/jq releases (uses "macos" instead of "darwin")
_os="${OS}"; [[ "${OS}" == "darwin" ]] && _os="macos"
TOOL_URL="https://github.com/jqlang/jq/releases/download/jq-${VERSION}/jq-${_os}-${ARCH}"
