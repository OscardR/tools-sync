#!/usr/bin/env bash
# shellcheck disable=SC2034
# jf – JFrog CLI (uses "mac" instead of "darwin")
_os="${OS}"; [[ "${OS}" == "darwin" ]] && _os="mac"
TOOL_URL="https://releases.jfrog.io/artifactory/jfrog-cli/v2-jf/${VERSION}/jfrog-cli-${_os}-${ARCH}/jf"
