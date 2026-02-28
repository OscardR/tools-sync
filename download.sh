#!/usr/bin/env bash
# tools-sync / download.sh
# Download all tools defined in config.yaml.
#
# Usage:
#   ./download.sh                   # Download all tools
#   ./download.sh kubectl helm jq   # Download only the listed tools
#   CONFIG_FILE=prod.yaml ./download.sh

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# ── Source libraries ─────────────────────────────────────────────────────────
# shellcheck source=lib/common.sh
source "${SCRIPT_DIR}/lib/common.sh"
# shellcheck source=lib/config.sh
source "${SCRIPT_DIR}/lib/config.sh"

# ── Pre-flight checks ───────────────────────────────────────────────────────
ensure_command curl
ensure_command yq
ensure_command tar

# ── Resolve configuration ───────────────────────────────────────────────────
export CONFIG_FILE="${CONFIG_FILE:-${SCRIPT_DIR}/config.yaml}"

OS="$(config_get_os)"
ARCH="$(config_get_arch)"
DOWNLOAD_DIR="$(config_get_download_dir)"

log_step "Platform:     ${OS}/${ARCH}"
log_step "Download dir: ${DOWNLOAD_DIR}"
log_step "Config file:  ${CONFIG_FILE}"
echo ""

# ── Determine which tools to download ────────────────────────────────────────
if [[ $# -gt 0 ]]; then
  TOOLS=("$@")
  log_info "Downloading specific tools: ${TOOLS[*]}"
else
  TOOLS=()
  while IFS= read -r tool; do
    TOOLS+=("${tool}")
  done < <(config_get_tool_list)
  log_info "Downloading all tools (${#TOOLS[@]} total)"
fi
echo ""

# ── Download a single tool ───────────────────────────────────────────────────
# Each tool script in tools/ sets these variables:
#   TOOL_URL      (required) – URL to download
#   TOOL_BINARY   (optional) – binary name if different from tool name
#   TOOL_POST_CMD (optional) – command to run after download (e.g. extraction)
#
# The tool script receives these env vars: VERSION, OS, ARCH, OUT_DIR
download_tool() {
  local tool="$1"
  local version="$2"
  local out_dir="$3"

  # Script file: hyphens → underscores
  local script_name
  script_name="$(echo "${tool}" | tr '-' '_')"
  local script_file="${SCRIPT_DIR}/tools/${script_name}.sh"

  if [[ ! -f "${script_file}" ]]; then
    log_error "Download script not found: ${script_file}"
    return 1
  fi

  local binary_name="${tool}"
  mkdir -p "${out_dir}"

  # Reset tool-script variables
  TOOL_URL=""
  TOOL_BINARY=""
  TOOL_POST_CMD=""

  # Export context for tool scripts
  export VERSION="${version}" OS ARCH OUT_DIR="${out_dir}"

  # Source the tool script (sets TOOL_URL, optionally TOOL_BINARY, TOOL_POST_CMD)
  # shellcheck disable=SC1090
  source "${script_file}"

  if [[ -z "${TOOL_URL}" ]]; then
    log_error "TOOL_URL not set by ${script_file}"
    return 1
  fi

  [[ -n "${TOOL_BINARY}" ]] && binary_name="${TOOL_BINARY}"

  # Check if already downloaded
  if [[ -f "${out_dir}/${binary_name}" ]]; then
    log_info "${tool} ${version} already downloaded"
    return 0
  fi

  # Determine download target
  local download_target
  if [[ -n "${TOOL_POST_CMD}" ]]; then
    # Download to a temp file; post_cmd will extract the binary
    download_target="${out_dir}/${binary_name}.download"
  else
    download_target="${out_dir}/${binary_name}"
  fi

  # Download
  if ! download_file "${TOOL_URL}" "${download_target}"; then
    return 1
  fi

  # Run post-download command (e.g. extract archive)
  if [[ -n "${TOOL_POST_CMD}" ]]; then
    if ! eval "${TOOL_POST_CMD}"; then
      log_error "Post-download command failed for ${tool}"
      return 1
    fi
    rm -f "${download_target}"
  fi

  # Make binary executable
  if [[ -f "${out_dir}/${binary_name}" ]]; then
    chmod +x "${out_dir}/${binary_name}"
  fi

  log_info "${tool} ${version} ✅"
}

# ── Download loop ────────────────────────────────────────────────────────────
downloaded=0
skipped=0
failed=0

for tool in "${TOOLS[@]}"; do
  version="$(config_get_tool_version "${tool}")"
  if [[ -z "${version}" || "${version}" == "null" ]]; then
    log_warn "No version found for '${tool}', skipping"
    skipped=$((skipped + 1))
    continue
  fi

  out_dir="${DOWNLOAD_DIR}/${tool}/${version}"

  log_step "Downloading ${tool} v${version}…"
  if download_tool "${tool}" "${version}" "${out_dir}"; then
    downloaded=$((downloaded + 1))
  else
    log_error "Failed to download ${tool} v${version}"
    failed=$((failed + 1))
  fi
  echo ""
done

# ── Summary ──────────────────────────────────────────────────────────────────
echo ""
echo "═══════════════════════════════════════════════════════"
log_step "Download summary"
log_info "  Downloaded: ${downloaded}"
log_info "  Skipped:    ${skipped}"
if (( failed > 0 )); then
  log_error "  Failed:     ${failed}"
else
  log_info "  Failed:     ${failed}"
fi
echo "═══════════════════════════════════════════════════════"

exit "${failed}"
