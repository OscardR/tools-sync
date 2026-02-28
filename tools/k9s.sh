#!/usr/bin/env bash
# shellcheck disable=SC2034
# k9s – from derailed/k9s GitHub releases (capitalised OS)
_os="$(echo "${OS}" | sed 's/linux/Linux/;s/darwin/Darwin/')"
TOOL_URL="https://github.com/derailed/k9s/releases/download/v${VERSION}/k9s_${_os}_${ARCH}.tar.gz"
TOOL_POST_CMD="tar -xzf '${OUT_DIR}/k9s.download' -C '${OUT_DIR}' k9s"
