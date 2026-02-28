#!/usr/bin/env bash
# tools-sync / publish-s3.sh
# Publish downloaded tool binaries to an S3 bucket.
#
# Usage:
#   ./publish-s3.sh          # Upload all downloaded tools to S3
#   ./publish-s3.sh --sync   # Use aws s3 sync instead of individual uploads
#
# Requires: AWS CLI configured with appropriate credentials.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# ── Source libraries ─────────────────────────────────────────────────────────
# shellcheck source=lib/common.sh
source "${SCRIPT_DIR}/lib/common.sh"
# shellcheck source=lib/config.sh
source "${SCRIPT_DIR}/lib/config.sh"
# shellcheck source=lib/s3.sh
source "${SCRIPT_DIR}/lib/s3.sh"

# ── Pre-flight checks ───────────────────────────────────────────────────────
ensure_command aws
ensure_command yq

# ── Resolve configuration ───────────────────────────────────────────────────
export CONFIG_FILE="${CONFIG_FILE:-${SCRIPT_DIR}/config.yaml}"

DOWNLOAD_DIR="$(config_get_download_dir)"
BUCKET="$(config_get '.s3.bucket')"
REGION="$(config_get '.s3.region // "us-east-1"')"

log_step "S3 Bucket:    s3://${BUCKET}"
log_step "Region:       ${REGION}"
log_step "Download dir: ${DOWNLOAD_DIR}"
echo ""

# ── Publish ──────────────────────────────────────────────────────────────────
if [[ "${1:-}" == "--sync" ]]; then
  log_info "Using aws s3 sync mode"
  s3_sync_dir "${DOWNLOAD_DIR}"
else
  log_info "Uploading individual files"
  s3_upload_all "${DOWNLOAD_DIR}"
fi
