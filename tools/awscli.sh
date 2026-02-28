#!/usr/bin/env bash
# shellcheck disable=SC2034
# awscli – AWS CLI v2 bundled installer
# NOTE: AWS CLI v2 is a bundled installer, not a single binary.
_arch="${ARCH}"
[[ "${ARCH}" == "amd64" ]] && _arch="x86_64"
[[ "${ARCH}" == "arm64" ]] && _arch="aarch64"

if [[ "${OS}" == "linux" ]]; then
  TOOL_URL="https://awscli.amazonaws.com/awscli-exe-linux-${_arch}-${VERSION}.zip"
  TOOL_BINARY="aws"
  TOOL_POST_CMD="unzip -q -o '${OUT_DIR}/aws.download' -d '${OUT_DIR}' && mv '${OUT_DIR}/aws' '${OUT_DIR}/aws-installer'"
elif [[ "${OS}" == "darwin" ]]; then
  TOOL_URL="https://awscli.amazonaws.com/AWSCLIV2-${VERSION}.pkg"
  TOOL_BINARY="AWSCLIV2.pkg"
  # No post-processing needed for macOS pkg
fi
