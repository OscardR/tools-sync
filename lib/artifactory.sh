#!/usr/bin/env bash
# tools-sync / lib / artifactory.sh
# Upload helpers for JFrog Artifactory.

set -euo pipefail

# ── Configuration ────────────────────────────────────────────────────────────
# Reads connection details from config.yaml and credentials from env vars:
#   ARTIFACTORY_USER  – username or e-mail
#   ARTIFACTORY_TOKEN – password or API token / API key

_artifactory_base_url() {
  config_get '.artifactManager.url'
}

_artifactory_repo() {
  config_get '.artifactManager.repository'
}

_artifactory_validate_auth() {
  if [[ -z "${ARTIFACTORY_USER:-}" || -z "${ARTIFACTORY_TOKEN:-}" ]]; then
    log_error "ARTIFACTORY_USER and ARTIFACTORY_TOKEN must be set"
    return 1
  fi
}

# ── Public API ───────────────────────────────────────────────────────────────

# Check whether an artifact already exists in the repository.
# Usage: artifactory_check_exists <repo_path>
# Returns: 0 if exists, 1 otherwise.
artifactory_check_exists() {
  local repo_path="$1"
  local url
  url="$(_artifactory_base_url)/$(_artifactory_repo)/${repo_path}"

  local http_code
  http_code=$(curl -s -o /dev/null -w "%{http_code}" \
    -u "${ARTIFACTORY_USER}:${ARTIFACTORY_TOKEN}" \
    "${url}")

  [[ "${http_code}" == "200" ]]
}

# Upload a file to Artifactory.
# Usage: artifactory_upload <local_file> <repo_path>
#   local_file – path to the local file
#   repo_path  – target path inside the repository (e.g. kubectl/1.32.1/kubectl-linux-amd64)
artifactory_upload() {
  local local_file="$1"
  local repo_path="$2"
  local url
  url="$(_artifactory_base_url)/$(_artifactory_repo)/${repo_path}"

  # Skip if already uploaded
  if artifactory_check_exists "${repo_path}"; then
    log_info "Artifact already exists, skipping: ${repo_path}"
    return 0
  fi

  # Compute checksums for Artifactory deploy-with-checksum
  local sha256
  if command -v sha256sum &>/dev/null; then
    sha256="$(sha256sum "${local_file}" | awk '{print $1}')"
  elif command -v shasum &>/dev/null; then
    sha256="$(shasum -a 256 "${local_file}" | awk '{print $1}')"
  else
    sha256=""
  fi

  log_info "Uploading ${local_file} → ${repo_path}"

  if ! curl -fSL \
    -u "${ARTIFACTORY_USER}:${ARTIFACTORY_TOKEN}" \
    -T "${local_file}" \
    -H "X-Checksum-Sha256: ${sha256}" \
    "${url}" \
    -o /dev/null -w "HTTP %{http_code}"; then
    log_error "Failed to upload ${local_file} to ${url}"
    return 1
  fi

  log_info "Uploaded ✓  ${repo_path}"
}

# Upload all tool binaries found in the downloads directory.
# Directory structure expected: <download_dir>/<tool>/<version>/<binary>
# Repo path convention:         <tool>/<version>/<binary>
artifactory_upload_all() {
  local download_dir="$1"

  if [[ ! -d "${download_dir}" ]]; then
    log_error "Download directory not found: ${download_dir}"
    return 1
  fi

  local uploaded=0
  local skipped=0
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
        local repo_path="${tool_name}/${version}/${filename}"

        if artifactory_upload "${file}" "${repo_path}"; then
          uploaded=$((uploaded + 1))
        else
          failed=$((failed + 1))
        fi
      done
    done
  done

  echo ""
  log_step "Artifactory upload summary: ${uploaded} uploaded, ${skipped} skipped, ${failed} failed"
}
