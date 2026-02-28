#!/usr/bin/env bash
# shellcheck disable=SC2034
# podman – static remote client for Linux, macOS pkg installer for Darwin
if [[ "${OS}" == "linux" ]]; then
  TOOL_URL="https://github.com/containers/podman/releases/download/v${VERSION}/podman-remote-static-${OS}_${ARCH}.tar.gz"
  TOOL_POST_CMD="tar -xzf '${OUT_DIR}/podman.download' -C '${OUT_DIR}' --strip-components=1 && \
    [[ -f '${OUT_DIR}/podman-remote-static-${OS}_${ARCH}' ]] && mv '${OUT_DIR}/podman-remote-static-${OS}_${ARCH}' '${OUT_DIR}/podman' || true"
elif [[ "${OS}" == "darwin" ]]; then
  TOOL_URL="https://github.com/containers/podman/releases/download/v${VERSION}/podman-installer-macos-${ARCH}.pkg"
  TOOL_BINARY="podman-installer.pkg"
fi
