#!/usr/bin/env bash
# Render the FendarOS start-up and shutdown screens with the real Plymouth
# (X11 renderer in Xvfb) at several screen shapes, and check them:
#   - every state draws (firmware hand-off, starting, shutting down, restarting,
#     installing updates, recovery with a system message, disk password)
#   - the thin line moves, except with reduced motion (frames then identical)
#   - nothing is cut off at 720p, 4:3, 16:10, portrait and 800x600
#   sudo tests/plymouth-preview.sh [outdir]
# Needs: plymouth, plymouth-x11, plymouth-label, xvfb, imagemagick, xdotool,
# fonts-inter, and PyQt6 or PySide6 (to draw the words).
set -Eeuo pipefail
cd "$(dirname "$0")/.."
ROOT="$PWD"
OUT="$(mkdir -p "${1:-previews}" && cd "${1:-previews}" && pwd)"
[[ $EUID -eq 0 ]] || { echo "Run as root (plymouthd needs it)"; exit 1; }
export FENDAROS_BOOT_SHARE="$ROOT/fendaros/files/usr/share/fendaros/boot"
export FENDAROS_BOOT_STATE="$OUT/.state"
GEN="$ROOT/fendaros/files/usr/local/sbin/fendaros-boot-screens"
THEMES=/usr/share/plymouth/themes
FIX="$ROOT/tests/fixtures/firmware-logo.bmp"
mkdir -p /etc/plymouth
printf '[Daemon]\nTheme=fendaros\nShowDelay=0\n' > /etc/plymouth/plymouthd.conf
fails=0
fail() { echo "FAIL: $*"; fails=$((fails + 1)); }

XPID=""
cleanup() {
    plymouth quit 2>/dev/null || true
    if [[ -n "$XPID" ]]; then kill "$XPID" 2>/dev/null || true; fi
    rm -rf "$THEMES"/fendaros-t-*
}
trap cleanup EXIT

start_x() {   # start_x WxH
    if [[ -n "$XPID" ]]; then kill "$XPID" 2>/dev/null || true; wait "$XPID" 2>/dev/null || true; fi
    export DISPLAY=:91
    Xvfb "$DISPLAY" -screen 0 "${1}x24" -nolisten tcp >/dev/null 2>&1 &
    XPID=$!
    sleep 1.5
}

# theme NAME WxH [generate options...]: a variant of the theme for this screen
theme() {
    local name="$1" size="$2"; shift 2
    python3 "$GEN" generate --out "$THEMES/$name" --name "$name" --native "$size" "$@" >/dev/null
}

# run NAME MODE SHOTS... ; a shot is "seconds:file" (seconds since the splash
# appeared); extra actions: "msg:TEXT" shows a system message, "pw" asks for a password
run() {
    local name="$1" mode="$2"; shift 2
    local script=/tmp/fendaros-ply-run.sh last=0 step t
    {
        echo '#!/bin/bash'
        echo "export DISPLAY=$DISPLAY"
        echo "plymouthd --no-daemon --mode=$mode --debug --debug-file=\"$OUT/plymouth-debug-$name-$mode.log\" --kernel-command-line=\"quiet splash plymouth.splash=$name plymouth.ignore-serial-consoles plymouth.ignore-udev\" --tty=\"\$(tty)\" &"
        echo 'sleep 1.2'
        echo 'plymouth --show-splash'
        for step in "$@"; do
            case "$step" in
                msg:*) echo "plymouth display-message --text=\"${step#msg:}\"" ;;
                wait:*) t="${step#wait:}"
                   echo "sleep $(python3 -c "print(max(0.0, $t - $last))")"
                   last="$t" ;;
                pw) echo '(plymouth ask-for-password --prompt="Please unlock disk nvme0n1p3_crypt" >/dev/null 2>&1 &)'
                    echo 'sleep 0.4; xdotool key --delay 40 s e c r e t 2>/dev/null' ;;
                *) t="${step%%:*}"
                   echo "sleep $(python3 -c "print(max(0.0, $t - $last))")"
                   echo "import -window root \"$OUT/${step#*:}.png\""
                   last="$t" ;;
            esac
        done
        echo 'plymouth quit'
        echo 'sleep 0.3'
    } > "$script"
    chmod +x "$script"
    timeout 60 script -qc "$script" /dev/null >/dev/null 2>&1 || true
    grep -q "executing script file" "$OUT/plymouth-debug-$name-$mode.log" 2>/dev/null || fail "$name ($mode): Plymouth did not run the script"
    if grep -iE "script error|parse error|error parsing|unknown function" "$OUT/plymouth-debug-$name-$mode.log" >/dev/null 2>&1; then
        fail "$name ($mode): script error"; grep -iE "script error|parse error|error parsing|unknown function" "$OUT/plymouth-debug-$name-$mode.log" | head -5
    fi
}

colours() { convert "$1" -format %k info:; }
same() { [[ "$(compare -metric AE "$1" "$2" null: 2>&1 || true)" == "0" ]]; }
# content box: everything that is not the background, as WxH+X+Y
box() { convert "$1" -bordercolor '#05070b' -border 1 -fuzz 25% -trim -format '%w %h %X %Y\n' info: 2>/dev/null; }

check_shot() {   # check_shot FILE MIN_COLOURS
    local f="$OUT/$1.png"
    [[ -s "$f" ]] || { fail "no $1.png"; return; }
    local c; c=$(colours "$f")
    (( c >= $2 )) || fail "$1 looks empty ($c colours)"
}

check_inside() {  # check_inside FILE W H : drawn content stays clear of the edges
    local f="$OUT/$1.png" w h x y
    read -r w h x y < <(box "$f") || { fail "$1: could not measure"; return; }
    x=${x#+}; y=${y#+}
    (( x >= 2 && y >= 2 && x + w <= $2 && y + h <= $3 )) || fail "$1: content touches the edge (${w}x${h} at $x,$y on $2x$3)"
}

# ---------------------------------------------------------------- 1080p: every state
start_x 1920x1080
# a warm-up run first (a cold test machine draws its first frame late), and the
# firmware logo held for 2 s instead of 0.6 s, so the pictures are not a race
theme fendaros-t-handoff 1920x1080 --firmware-logo "$FIX" --firmware-offset 810,420 --reduced-motion no --firmware-hold 2
run fendaros-t-handoff boot 1:warm-up
# (moving line: two later pictures, 0.75 s and 1.3 s on, so one of them always
#  catches the line somewhere else, whatever the test machine's timing)
run fendaros-t-handoff boot 0.8:boot-0-firmware 2.2:boot-1-crossfade 3.0:boot-2-starting 3.75:boot-3-starting-later 4.3:boot-4-starting-later
theme fendaros-t-plain 1920x1080 --firmware-logo none --reduced-motion no
run fendaros-t-plain boot 1.6:boot-no-firmware-logo
run fendaros-t-plain shutdown 0.9:shutdown 1.65:shutdown-later 2.2:shutdown-later2
run fendaros-t-plain reboot 0.9:restart
run fendaros-t-plain updates 0.9:updates
run fendaros-t-plain boot wait:0.6 msg:"Checking the file system on /dev/nvme0n1p2" 1.4:recovery
run fendaros-t-plain boot wait:0.6 pw 1.6:password
theme fendaros-t-still 1920x1080 --firmware-logo "$FIX" --firmware-offset 810,420 --reduced-motion yes --firmware-hold 2
run fendaros-t-still boot 0.8:still-0-firmware 3.0:still-1-starting 3.75:still-2-starting-later
run fendaros-t-still shutdown 0.5:still-shutdown 1.25:still-shutdown-later

for s in boot-0-firmware boot-1-crossfade boot-2-starting boot-no-firmware-logo shutdown restart updates recovery password still-1-starting still-shutdown; do
    check_shot "$s" 40
done
same "$OUT/boot-2-starting.png" "$OUT/boot-3-starting-later.png" && same "$OUT/boot-2-starting.png" "$OUT/boot-4-starting-later.png" \
    && fail "the line does not move while starting"
same "$OUT/shutdown.png" "$OUT/shutdown-later.png" && same "$OUT/shutdown.png" "$OUT/shutdown-later2.png" \
    && fail "the line does not move while shutting down"
same "$OUT/still-1-starting.png" "$OUT/still-2-starting-later.png" || fail "reduced motion: the start-up screen still moves"
same "$OUT/still-shutdown.png" "$OUT/still-shutdown-later.png" || fail "reduced motion: the shutdown screen still moves"
same "$OUT/boot-0-firmware.png" "$OUT/boot-2-starting.png" && fail "the firmware logo never gives way to FendarOS"
# the firmware logo is drawn exactly where the firmware put it (top-left corner at
# 810,420: its 4-pixel frame starts 2 pixels in), and nothing else is on screen
px=$(convert "$OUT/boot-0-firmware.png" -crop 1x1+960+423 -format '%[fx:int(255*r)]' info: 2>/dev/null || echo 0)
(( px > 200 )) || fail "firmware logo not at the firmware's position (pixel 960,423 = $px)"
read -r w h x y < <(convert "$OUT/boot-0-firmware.png" -bordercolor black -border 1 -fuzz 3% -trim -format '%w %h %X %Y\n' info:)
# (813,423: +1 for the border added for measuring)
[[ "$w $h ${x#+} ${y#+}" == "296 116 813 423" ]] || fail "firmware stage shows more than the logo, or moved it ($w x $h at $x,$y)"

# ---------------------------------------------------------------- other screen shapes
for size in 1280x720 1280x800 1024x768 1080x1920 800x600; do
    w=${size%x*}; h=${size#*x}
    start_x "$size"
    theme "fendaros-t-$size" "$size" --firmware-logo "$FIX" --firmware-offset $(( (w - 300) / 2 )),$(( h * 2 / 5 )) --reduced-motion no
    run "fendaros-t-$size" boot 1.6:"boot-$size"
    run "fendaros-t-$size" shutdown 0.9:"shutdown-$size"
    for s in "boot-$size" "shutdown-$size"; do
        check_shot "$s" 30
        check_inside "$s" "$w" "$h"
    done
done

# a contact sheet of every screen, for people to look at
montage -label '%t' -font DejaVu-Sans -pointsize 18 -geometry 480x270+8+8 -background '#111' -fill '#ddd' \
    "$OUT"/boot-0-firmware.png "$OUT"/boot-1-crossfade.png "$OUT"/boot-2-starting.png "$OUT"/shutdown.png \
    "$OUT"/restart.png "$OUT"/updates.png "$OUT"/recovery.png "$OUT"/password.png \
    "$OUT"/boot-1280x720.png "$OUT"/boot-1024x768.png "$OUT"/boot-1080x1920.png "$OUT"/shutdown-800x600.png \
    "$OUT/boot-screens-sheet.png" 2>/dev/null || true

rm -rf "$OUT/.state"
chmod -R a+rX "$OUT"
[[ -n "${SUDO_UID:-}" ]] && chown -R "$SUDO_UID:${SUDO_GID:-$SUDO_UID}" "$OUT"
if (( fails )); then echo "$fails problem(s); see $OUT"; exit 1; fi
echo "Start-up and shutdown screens OK: $OUT"
