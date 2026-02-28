#!/usr/bin/env bash
# shellcheck disable=SC2034
# eksctl – tarball from GitHub releases (capitalised OS names)
_os="$(echo "${OS}" | sed 's/linux/Linux/;s/darwin/Darwin/')"
TOOL_URL="https://github.com/eksctl-io/eksctl/releases/download/v${VERSION}/eksctl_${_os}_${ARCH}.tar.gz"
TOOL_POST_CMD="tar -xzf '${OUT_DIR}/eksctl.download' -C '${OUT_DIR}' eksctl"
