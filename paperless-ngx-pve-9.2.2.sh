#!/usr/bin/env bash
set -euo pipefail

SCRIPT_URL="https://raw.githubusercontent.com/community-scripts/ProxmoxVE/main/ct/paperless-ngx.sh"

tmp_script="$(mktemp)"
patched_script="$(mktemp)"
trap 'rm -f "$tmp_script" "$patched_script"' EXIT

curl -fsSL "$SCRIPT_URL" -o "$tmp_script"

awk '
  $0 == "start" && !inserted {
    print "# PVE 9.2.x compatibility override."
    print "# Upstream core.func currently allows PVE 9.0-9.1 only, so override"
    print "# pve_check after build.func is sourced and before start runs."
    print "pve_check() {"
    print "  local PVE_VER MINOR"
    print "  PVE_VER=\"$(pveversion | awk -F/ '\''{print $2}'\'' | awk -F- '\''{print $1}'\'')\""
    print "  if [[ \"$PVE_VER\" =~ ^8\\.([0-9]+) ]]; then"
    print "    MINOR=\"${BASH_REMATCH[1]}\""
    print "    (( MINOR >= 0 && MINOR <= 9 )) && return 0"
    print "  fi"
    print "  if [[ \"$PVE_VER\" =~ ^9\\.([0-9]+) ]]; then"
    print "    MINOR=\"${BASH_REMATCH[1]}\""
    print "    (( MINOR >= 0 && MINOR <= 2 )) && return 0"
    print "  fi"
    print "  msg_error \"This version of Proxmox VE is not supported by this compatibility wrapper.\""
    print "  msg_error \"Supported versions: Proxmox VE 8.0-8.9 or 9.0-9.2\""
    print "  exit 105"
    print "}"
    inserted=1
  }
  { print }
' "$tmp_script" > "$patched_script"

exec bash "$patched_script"
