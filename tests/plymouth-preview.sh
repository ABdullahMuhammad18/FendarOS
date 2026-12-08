#!/usr/bin/env bash
# Render the FendarOS boot animation with the real Plymouth (X11 renderer in Xvfb)
# and save screenshots: start of the fade-in, full logo, and the disk-unlock prompt.
#   sudo tests/plymouth-preview.sh [outdir]
# Needs: plymouth, plymouth-x11, plymouth-label, xvfb, imagemagick, xdotool (optional).
set -Eeuo pipefail
cd "$(dirname "$0")/.."
OUT="$(mkdir -p "${1:-previews}" && cd "${1:-previews}" && pwd)"
[[ $EUID -eq 0 ]] || { echo "Run as root (plymouthd needs it)"; exit 1; }

THEMES=/usr/share/plymouth/themes
rm -rf "$THEMES/fendaros"
cp -a fendaros/files/usr/share/plymouth/themes/fendaros "$THEMES/"
mkdir -p /etc/plymouth
printf '[Daemon]\nTheme=fendaros\nShowDelay=0\n' > /etc/plymouth/plymouthd.conf

export DISPLAY=:91
Xvfb "$DISPLAY" -screen 0 1600x900x24 >/dev/null 2>&1 &
XPID=$!
trap 'plymouth quit 2>/dev/null || true; kill $XPID 2>/dev/null || true' EXIT
sleep 2

cat > /tmp/fendaros-ply-run.sh <<RUN
#!/bin/bash
export DISPLAY=$DISPLAY
plymouthd --no-daemon --debug --debug-file="$OUT/plymouth-debug.log" \
  --kernel-command-line="quiet splash plymouth.ignore-serial-consoles plymouth.ignore-udev" --tty="\$(tty)" &
sleep 1.5
plymouth --show-splash; sleep 0.3
import -window root "$OUT/boot-start.png"
sleep 1.4
import -window root "$OUT/boot.png"
plymouth display-message --text="Checking the file system on /dev/nvme0n1p2"
(plymouth ask-for-password --prompt="Please unlock disk nvme0n1p3_crypt" >/dev/null 2>&1 &)
sleep 0.8
command -v xdotool >/dev/null && xdotool key --delay 50 s e c r e t
sleep 0.5
import -window root "$OUT/boot-unlock.png"
plymouth quit
RUN
chmod +x /tmp/fendaros-ply-run.sh
timeout 60 script -qc /tmp/fendaros-ply-run.sh /dev/null >/dev/null 2>&1 || true

grep -q "executing script file" "$OUT/plymouth-debug.log" || { echo "FAIL: Plymouth did not run the FendarOS script"; exit 1; }
for f in boot-start boot boot-unlock; do [[ -s "$OUT/$f.png" ]] || { echo "FAIL: no $f.png"; exit 1; }; done
# A broken script leaves the screen a single colour: make sure the logo is there.
colours=$(convert "$OUT/boot.png" -format %k info:)
(( colours > 200 )) || { echo "FAIL: boot screen looks empty ($colours colours)"; exit 1; }
chmod -R a+rX "$OUT"
[[ -n "${SUDO_UID:-}" ]] && chown -R "$SUDO_UID:${SUDO_GID:-$SUDO_UID}" "$OUT"
echo "Plymouth preview OK: $OUT"
