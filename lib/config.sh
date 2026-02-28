#!/usr/bin/env bash
# tools-sync / lib / config.sh
# Configuration helpers – thin wrapper around yq for reading config.yaml.

set -euo pipefail

# Default config file location (override with CONFIG_FILE env var)
CONFIG_FILE="${CONFIG_FILE:-config.yaml}"

# ── Helpers ──────────────────────────────────────────────────────────────────

# Read a scalar value from the config.
# Usage: config_get ".artifactManager.url"
config_get() {
  local key="$1"
  yq eval "${key}" "${CONFIG_FILE}"
}

# List all tool names from the toolsVersions map (one per line).
config_get_tool_list() {
  yq eval '.toolsVersions | keys | .[]' "${CONFIG_FILE}"
}

# Get the version for a specific tool.
# Usage: config_get_tool_version "kubectl"
config_get_tool_version() {
  local tool_name="$1"
  yq eval ".toolsVersions.\"${tool_name}\"" "${CONFIG_FILE}"
}

# ── Platform helpers ─────────────────────────────────────────────────────────

# Return the configured platform OS, or auto-detect.
config_get_os() {
  local platform
  platform="$(config_get '.platform // ""')"
  if [[ -n "${platform}" && "${platform}" != "null" ]]; then
    echo "${platform}" | cut -d'/' -f1
  else
    detect_os
  fi
}

# Return the configured platform arch, or auto-detect.
config_get_arch() {
  local platform
  platform="$(config_get '.platform // ""')"
  if [[ -n "${platform}" && "${platform}" != "null" ]]; then
    echo "${platform}" | cut -d'/' -f2
  else
    detect_arch
  fi
}

# Return the configured download directory (default: ./downloads).
config_get_download_dir() {
  local dir
  dir="$(config_get '.downloadDir // "./downloads"')"
  echo "${dir}"
}
