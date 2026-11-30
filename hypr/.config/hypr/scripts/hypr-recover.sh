#!/usr/bin/env bash
# Watches Hyprland and repairs the session after a crash.
#
# When Hyprland crashes, start-hyprland's watchdog starts it again in safe
# mode: no config, no autostart, only a "Safe Mode" dialog. This script sees
# the new instance and then:
#   1. loads the config (clicks "Load config" on the dialog through a virtual
#      mouse; falls back to `hyprctl eval dofile(...)`),
#   2. runs the autostart again (AUTOSTART() in hyprland.lua),
#   3. points systemd/D-Bus at the new instance and restarts the portal,
#   4. starts the guppi screens again if they were open before the crash.
# More than 3 crashes in 10 minutes: it stops repairing and leaves safe mode
# alone (the config itself may be what crashes).
#
# Runs as the user unit hypr-recover.service. Log: ~/.local/state/hypr-recover.log
#   hypr-recover.sh            watch (the service)
#   hypr-recover.sh --now      repair the running instance once
set -uo pipefail

HERE="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
RUN="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
LOG="${XDG_STATE_HOME:-$HOME/.local/state}/hypr-recover.log"
GUPPI="${GUPPI_URL:-http://127.0.0.1:7171}"
mkdir -p "$(dirname "$LOG")"

log() { echo "$(date '+%F %T') $*" >>"$LOG"; }

# The newest Hyprland instance that answers.
current_sig() {
  local d
  for d in $(ls -t "$RUN/hypr" 2>/dev/null); do
    [ -S "$RUN/hypr/$d/.socket.sock" ] || continue
    HYPRLAND_INSTANCE_SIGNATURE="$d" timeout 2 hyprctl version >/dev/null 2>&1 && { echo "$d"; return; }
  done
}

hc() { HYPRLAND_INSTANCE_SIGNATURE="$SIG" timeout 5 hyprctl "$@" 2>/dev/null; }

safe_mode() { pgrep -a -x Hyprland | grep -q -- "--safe-mode"; }

# The config defines AUTOSTART(); safe mode's built-in config does not.
config_loaded() { [ "$(hc repl 'type(AUTOSTART)' | tr -d '[:space:]')" = "function" ]; }

load_config() {
  local i dlg
  for i in $(seq 1 20); do  # the dialog appears a moment after start
    dlg="$(hc clients -j | jq -c 'first(.[] | select(.class == "hyprland-dialog")) // empty')"
    [ -n "$dlg" ] && break
    sleep 0.5
  done
  if [ -n "$dlg" ]; then
    # "Load config" is the first of three buttons along the bottom edge
    local x y w h
    read -r x y w h < <(jq -r '"\(.at[0]) \(.at[1]) \(.size[0]) \(.size[1])"' <<<"$dlg")
    hc dispatch "hl.dsp.cursor.move({x = $((x + w * 324 / 1000)), y = $((y + h - 20))})" >/dev/null
    sleep 0.3
    python3 "$HERE/hypr-click.py" && sleep 2
    config_loaded && { log "config loaded (dialog button)"; return 0; }
    log "clicking the dialog did not load the config"
  fi
  hc eval 'dofile(os.getenv("HOME") .. "/.config/hypr/hyprland.lua")' >/dev/null
  sleep 1
  config_loaded && { log "config loaded (dofile)"; return 0; }
  log "could not load the config"
  return 1
}

repair() {
  local screens="$1"
  log "repairing $SIG (safe mode, screens were ${screens})"
  load_config || { notify-send -u critical "Hyprland crashed" "Could not load the config; use the Safe Mode dialog."; return; }
  # safe mode set up the cursor before the config's XCURSOR_THEME existed
  hc setcursor "$(hc repl 'os.getenv("XCURSOR_THEME")' | tr -d "[:space:]'\"")" "$(hc repl 'os.getenv("XCURSOR_SIZE")' | tr -d "[:space:]'\"")" >/dev/null
  hc eval 'AUTOSTART()' >/dev/null && log "autostart run"
  systemctl --user set-environment "HYPRLAND_INSTANCE_SIGNATURE=$SIG" "WAYLAND_DISPLAY=${WAYLAND_DISPLAY:-wayland-1}"
  dbus-update-activation-environment --systemd "HYPRLAND_INSTANCE_SIGNATURE=$SIG" "WAYLAND_DISPLAY=${WAYLAND_DISPLAY:-wayland-1}" 2>/dev/null
  systemctl --user restart xdg-desktop-portal-hyprland 2>/dev/null
  # close the dialog if it is still there (the click may have missed)
  pkill -x hyprland-dialog 2>/dev/null
  if [ "$screens" = on ]; then
    sleep 3
    curl -s -m 10 -X POST "$GUPPI/api/screens/start?force=true" >/dev/null && log "guppi screens started"
  fi
  notify-send "Hyprland crashed" "Restored: config, autostart$([ "$screens" = on ] && echo ", guppi screens")."
  log "repaired"
}

if [ "${1:-}" = "--now" ]; then
  SIG="$(current_sig)"
  [ -n "$SIG" ] || { echo "no Hyprland running"; exit 1; }
  if config_loaded || ! safe_mode; then echo "not in safe mode, nothing to do"; else repair off; fi
  exit 0
fi

log "watching"
SIG="$(current_sig)"
LAST="$SIG"
SCREENS=off
CRASHES=()
while true; do
  sleep 2
  SIG="$(current_sig)"
  [ -n "$SIG" ] || continue
  if [ "$SIG" = "$LAST" ]; then
    # remember whether the guppi screens are open, for after a crash
    if hc clients -j | jq -e 'any(.[]; .title | startswith("GUPPI · "))' >/dev/null; then SCREENS=on; else SCREENS=off; fi
    continue
  fi
  LAST="$SIG"
  sleep 1
  if ! safe_mode; then
    log "new Hyprland $SIG (normal start, nothing to do)"
    continue
  fi
  now=$(date +%s)
  recent=()
  for t in "${CRASHES[@]}"; do [ $((now - t)) -lt 600 ] && recent+=("$t"); done
  CRASHES=("${recent[@]}" "$now")
  if [ "${#CRASHES[@]}" -gt 3 ]; then
    log "crash $(( ${#CRASHES[@]} )) in 10 min: leaving safe mode alone"
    notify-send -u critical "Hyprland keeps crashing" "Staying in safe mode. Log: $LOG"
    continue
  fi
  repair "$SCREENS"
done
