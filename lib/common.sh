#!/usr/bin/env bash
# tools-sync / lib / common.sh
# Shared utilities: logging, platform detection, download helpers.

set -euo pipefail

# ── Colours ──────────────────────────────────────────────────────────────────
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
CYAN='\033[0;36m'
BOLD='\033[1m'
RESET='\033[0m'

# ── Logging ──────────────────────────────────────────────────────────────────
log_info()  { echo -e "${GREEN}[INFO]${RESET}  $*"; }
log_warn()  { echo -e "${YELLOW}[WARN]${RESET}  $*" >&2; }
log_error() { echo -e "${RED}[ERROR]${RESET} $*" >&2; }
log_step()  { echo -e "${CYAN}${BOLD}▶${RESET} $*"; }

# ── Platform detection ───────────────────────────────────────────────────────
detect_os() {
  local os
  os="$(uname -s | tr '[:upper:]' '[:lower:]')"
  case "${os}" in
    linux*)  echo "linux"  ;;
    darwin*) echo "darwin" ;;
    *)       log_error "Unsupported OS: ${os}"; exit 1 ;;
  esac
}

detect_arch() {
  local arch
  arch="$(uname -m)"
  case "${arch}" in
    x86_64|amd64)  echo "amd64"  ;;
    aarch64|arm64) echo "arm64"  ;;
    *)             log_error "Unsupported architecture: ${arch}"; exit 1 ;;
  esac
}

# ── Dependency checks ────────────────────────────────────────────────────────
ensure_command() {
  local cmd="$1"
  if ! command -v "${cmd}" &>/dev/null; then
    log_error "Required command not found: ${cmd}"
    exit 1
  fi
}

# ── Download helper ──────────────────────────────────────────────────────────
# Usage: download_file URL DEST [CHECKSUM]
#   URL      – remote URL to download
#   DEST     – local file path
#   CHECKSUM – optional sha256 checksum to verify (hex string)
download_file() {
  local url="$1"
  local dest="$2"
  local checksum="${3:-}"
  local max_retries=3
  local retry=0

  log_info "Downloading ${url}"

  while (( retry < max_retries )); do
    if curl -fSL --retry 3 --progress-bar -o "${dest}" "${url}"; then
      break
    fi
    retry=$((retry + 1))
    log_warn "Download failed (attempt ${retry}/${max_retries}), retrying…"
    sleep 2
  done

  if (( retry == max_retries )); then
    log_error "Failed to download ${url} after ${max_retries} attempts"
    return 1
  fi

  # Verify checksum if provided
  if [[ -n "${checksum}" ]]; then
    local actual
    if command -v sha256sum &>/dev/null; then
      actual="$(sha256sum "${dest}" | awk '{print $1}')"
    elif command -v shasum &>/dev/null; then
      actual="$(shasum -a 256 "${dest}" | awk '{print $1}')"
    else
      log_warn "No sha256sum/shasum available – skipping checksum verification"
      return 0
    fi

    if [[ "${actual}" != "${checksum}" ]]; then
      log_error "Checksum mismatch for ${dest}"
      log_error "  expected: ${checksum}"
      log_error "  actual:   ${actual}"
      rm -f "${dest}"
      return 1
    fi
    log_info "Checksum verified ✓"
  fi
}

# ── Directory helpers ────────────────────────────────────────────────────────
ensure_download_dir() {
  local dir="$1"
  mkdir -p "${dir}"
}

# ── Tool output directory ───────────────────────────────────────────────────
# Returns path: <download_dir>/<tool_name>/<version>/
tool_output_dir() {
  local download_dir="$1"
  local tool_name="$2"
  local version="$3"
  echo "${download_dir}/${tool_name}/${version}"
}
