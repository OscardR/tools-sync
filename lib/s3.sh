#!/usr/bin/env bash
# tools-sync / lib / s3.sh
# S3 publish helpers – uploads tool binaries to an S3 bucket.
# Requires the AWS CLI (`aws`).

set -euo pipefail

# ── Configuration ────────────────────────────────────────────────────────────

_s3_bucket() {
  config_get '.s3.bucket'
}

_s3_region() {
  config_get '.s3.region // "us-east-1"'
}

# ── Public API ───────────────────────────────────────────────────────────────

# Upload a single file to S3.
# Usage: s3_upload <local_file> <s3_key>
s3_upload() {
  local local_file="$1"
  local s3_key="$2"
  local bucket region s3_uri

  bucket="$(_s3_bucket)"
  region="$(_s3_region)"
  s3_uri="s3://${bucket}/${s3_key}"

  log_info "Uploading ${local_file} → ${s3_uri}"

  if ! aws s3 cp "${local_file}" "${s3_uri}" --region "${region}" --no-progress; then
    log_error "Failed to upload ${local_file} to ${s3_uri}"
    return 1
  fi

  log_info "Uploaded ✓  ${s3_uri}"
}

# Sync the entire downloads directory to S3.
# Usage: s3_sync_dir <download_dir>
s3_sync_dir() {
  local download_dir="$1"
  local bucket region s3_uri

  bucket="$(_s3_bucket)"
  region="$(_s3_region)"
  s3_uri="s3://${bucket}/"

  log_info "Syncing ${download_dir} → ${s3_uri}"

  if ! aws s3 sync "${download_dir}" "${s3_uri}" --region "${region}" --no-progress; then
    log_error "S3 sync failed"
    return 1
  fi

  log_info "S3 sync complete ✓"
}

# Upload all tool binaries found in the downloads directory to S3.
# Directory structure expected: <download_dir>/<tool>/<version>/<binary>
s3_upload_all() {
  local download_dir="$1"

  if [[ ! -d "${download_dir}" ]]; then
    log_error "Download directory not found: ${download_dir}"
    return 1
  fi

  local uploaded=0
  local failed=0

  for tool_dir in "${download_dir}"/*/; do
    local tool_name
    tool_name="$(basename "${tool_dir}")"

    for version_dir in "${tool_dir}"/*/; do
      local version
      version="$(basename "${version_dir}")"

      for file in "${version_dir}"*; do
        [[ -f "${file}" ]] || continue
        local filename
        filename="$(basename "${file}")"
        local s3_key="${tool_name}/${version}/${filename}"

        if s3_upload "${file}" "${s3_key}"; then
          uploaded=$((uploaded + 1))
        else
          failed=$((failed + 1))
        fi
      done
    done
  done

  echo ""
  log_step "S3 upload summary: ${uploaded} uploaded, ${failed} failed"
}
