#!/usr/bin/env bash

tmux_status_collect_network() {
  local cache_file="${TMPDIR:-/tmp}/tmux_net_${UID:-0}.cache"
  network_color="#fb4934"
  if declare -F tmux_status_cache_fresh >/dev/null 2>&1 && tmux_status_cache_fresh "$cache_file" 15; then
    IFS= read -r network_label < "$cache_file" 2>/dev/null || true
    return 0
  fi

  default_iface="$(route -n get default 2>/dev/null | awk '/interface:/ { print $2; exit }' || true)"

  # Transport bandwidth is passive noise during normal development.
  # Reserve statusbar space for actionable information: only surface network
  # state when offline (no default route or IP is up).
  network_label=""
  if [ -z "$default_iface" ] && ! ipconfig getifaddr en0 >/dev/null 2>&1; then
    network_label="󰖪 offline"
  fi
  printf '%s\n' "$network_label" > "$cache_file" 2>/dev/null || true
}
