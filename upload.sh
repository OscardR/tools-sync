#!/usr/bin/env bash
# tools-sync / upload.sh
# Upload downloaded tool binaries to Artifactory.
#
# Usage:
#   ./upload.sh                             # Upload all downloaded tools
#   ARTIFACTORY_USER=x ARTIFACTORY_TOKEN=y ./upload.sh

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# ── Source libraries ─────────────────────────────────────────────────────────
# shellcheck source=lib/common.sh
source "${SCRIPT_DIR}/lib/common.sh"
# shellcheck source=lib/config.sh
source "${SCRIPT_DIR}/lib/config.sh"
# shellcheck source=lib/artifactory.sh
source "${SCRIPT_DIR}/lib/artifactory.sh"

# ── Pre-flight checks ───────────────────────────────────────────────────────
ensure_command curl
ensure_command yq

# ── Resolve configuration ───────────────────────────────────────────────────
export CONFIG_FILE="${CONFIG_FILE:-${SCRIPT_DIR}/config.yaml}"

DOWNLOAD_DIR="$(config_get_download_dir)"
REPO="$(config_get '.artifactManager.repository')"
URL="$(config_get '.artifactManager.url')"

log_step "Artifactory URL:  ${URL}"
log_step "Repository:       ${REPO}"
log_step "Download dir:     ${DOWNLOAD_DIR}"
echo ""

# ── Validate credentials ────────────────────────────────────────────────────
if [[ -z "${ARTIFACTORY_USER:-}" ]]; then
  log_error "ARTIFACTORY_USER environment variable is not set"
  exit 1
fi
if [[ -z "${ARTIFACTORY_TOKEN:-}" ]]; then
  log_error "ARTIFACTORY_TOKEN environment variable is not set"
  exit 1
fi

# ── Upload ───────────────────────────────────────────────────────────────────
artifactory_upload_all "${DOWNLOAD_DIR}"
