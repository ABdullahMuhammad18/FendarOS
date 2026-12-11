#!/usr/bin/env bash
# ok/no always succeed (A && ok || no is safe here); wait_for evaluates its
# argument later, so it is single-quoted on purpose.
# shellcheck disable=SC2015,SC2016,SC2034
# The sign-out / shutdown / restart screen, driven by a pretend Plasma session
# manager (tests/fake-shutdown.py) through fendaros-session-watch, as on a real
# desktop. Run inside a D-Bus session. With KWin running and SHOTS=DIR it also
# opens a real window, presses keys and takes pictures.
#   tests/power-screen-test.sh
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
BIN="${FENDAROS_BIN:-/usr/local/bin}"
SHOTS="${SHOTS:-}"
MODE="$(mktemp)"
LOGS="${LOGS:-$(mktemp -d)}"
mkdir -p "$LOGS"
export FENDAROS_POWER_DRY_RUN=1 FENDAROS_POWER_TIMEOUT=5 FENDAROS_POWER_SCREEN="$BIN/fendaros-power-screen"
rm -f /tmp/fendaros-power-screen-dry-run.log
fails=0
ok() { echo "PASS: $*"; }
no() { echo "FAIL: $*"; fails=$((fails + 1)); }
state() { busctl --user call org.fendaros.PowerScreen /org/fendaros/PowerScreen org.fendaros.PowerScreen State 2>/dev/null | sed -E 's/^s "(.*)"$/\1/'; }
up() { busctl --user list --no-legend 2>/dev/null | grep -q '^org\.fendaros\.PowerScreen '; }
wait_for() { local i; for i in $(seq 1 40); do eval "$1" && return 0; sleep 0.25; done; return 1; }
shot() { if [[ -n "$SHOTS" ]]; then import -window root "$SHOTS/$1.png" && echo "  picture $1"; fi; }
ask() { busctl --user call org.kde.Shutdown /Shutdown org.kde.Shutdown "$1"; }
close_screen() { pkill -f "fendaros-power-screen --state" 2>/dev/null; wait_for "! up"; sleep 0.3; }

python3 "$HERE/fake-shutdown.py" "$MODE" > "$LOGS/fake-shutdown.log" 2>&1 &
FAKE=$!
"$BIN/fendaros-session-watch" > "$LOGS/session-watch.log" 2>&1 &
WATCH=$!
trap 'kill $FAKE $WATCH 2>/dev/null; pkill -f "fendaros-power-screen --state" 2>/dev/null; rm -f "$MODE"' EXIT
sleep 1.5

echo "1. Shut down; an app opens a window (asking to save its work)"
echo never > "$MODE"
ask logoutAndShutdown
if wait_for up; then ok "a shutdown request shows the screen"; else no "no screen after a shutdown request"; fi
[[ "$(state)" == shutting_down* ]] && ok "state: shutting down" || no "state is '$(state)'"
sleep 1
shot 23a-power-shutting-down
if [[ -n "$SHOTS" ]]; then
    kwrite > "$LOGS/kwrite.log" 2>&1 &
    sleep 3
else
    busctl --user call org.fendaros.PowerScreen /org/fendaros/PowerScreen org.fendaros.PowerScreen WindowAppeared ss org.kde.kwrite "Untitled — KWrite"
fi
if wait_for '[[ "$(state)" == blocked* ]]'; then ok "a new window: the screen says which app ($(state))"; else no "no 'app is keeping' state ($(state))"; fi
shot 23b-power-blocked
ask logoutAndShutdown
sleep 1
[[ "$(pgrep -fc 'fendaros-power-screen --state')" -eq 1 ]] && ok "two requests: still one screen" || no "more than one screen"
if [[ -n "$SHOTS" ]]; then
    xdotool key Return
    sleep 1.5
    shot 23c-power-waiting-bar
    [[ "$(state)" == compact* ]] && ok "Enter (Go back) shrinks it to the small bar" || no "Enter did not go back ($(state))"
    pkill -f kwrite 2>/dev/null
fi
close_screen

echo "2. Shut down; nothing happens for a while; Force shutdown from the keyboard"
ask logoutAndShutdown
wait_for up
sleep 6.5
[[ "$(state)" == slow* ]] && ok "taking long: 'This is taking longer than usual'" || no "no slow state ($(state))"
shot 23d-power-slow
if [[ -n "$SHOTS" ]]; then
    xdotool key Tab Return
    wait_for "! up"
    grep -q "systemctl poweroff" /tmp/fendaros-power-screen-dry-run.log 2>/dev/null && ok "Tab, Enter (Force shutdown): systemctl poweroff (dry run)" || no "Force shutdown did not ask systemd"
fi
close_screen

echo "3. Restart; Plasma finishes closing apps"
echo "complete 2" > "$MODE"
ask logoutAndReboot
wait_for up
sleep 1
shot 23e-power-restarting
sleep 2.5
if up && [[ "$(state)" == restarting* ]]; then ok "after logoutComplete it stays until the session ends"; else no "wrong after logoutComplete ($(state))"; fi
close_screen

echo "4. Sign out; Plasma cancels (an app said no)"
echo "cancel 2" > "$MODE"
ask logout
if wait_for up && [[ "$(state)" == signing_out* ]]; then ok "sign-out screen"; else no "no sign-out screen ($(state))"; fi
sleep 0.8
shot 23f-power-signing-out
sleep 2
if wait_for "! up"; then ok "logoutCancelled: the screen goes away"; else no "screen still up after logoutCancelled"; fi

echo
if (( fails )); then echo "$fails problem(s)"; exit 1; fi
echo "Power screen OK"
