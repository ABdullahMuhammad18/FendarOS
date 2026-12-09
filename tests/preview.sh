#!/bin/bash
# Render FendarOS's own screens on a virtual X display, without booting the ISO:
# lock screen, login screen, desktop and start menu, app windows (with their
# titles). Runs as root inside a Debian 13 container where fendaros/setup.sh has
# already run (see .github/workflows/preview.yml). Pictures and logs go to $1.
set -u
OUT="$(realpath -m "${1:-preview}")"
HERE="$(cd "$(dirname "$0")" && pwd)"
mkdir -p "$OUT"
chmod 777 "$OUT"

# An English (US) locale, as on an installed system.
DEBIAN_FRONTEND=noninteractive apt-get install -y -qq locales >/dev/null
sed -i 's/^# *en_US.UTF-8/en_US.UTF-8/' /etc/locale.gen && locale-gen >/dev/null

# Two people, made after setup so they start from /etc/skel like new accounts.
id alex >/dev/null 2>&1 || useradd -m -s /bin/bash -c "Alex Morgan" alex
id sam >/dev/null 2>&1 || useradd -m -s /bin/bash -c "Sam Lee" sam
echo alex:alex | chpasswd
echo "alex ALL=(ALL) NOPASSWD: ALL" > /etc/sudoers.d/preview
# Sam has picked a profile picture (as Settings > Users would store it).
install -D -m 644 /usr/share/plasma/avatars/fendaros-sunrise.png /var/lib/AccountsService/icons/sam

Xvfb :99 -screen 0 1920x1080x24 +extension GLX +render -noreset > "$OUT/xvfb.log" 2>&1 &
sleep 3
runuser -u alex -- env -i HOME=/home/alex USER=alex LOGNAME=alex SHELL=/bin/bash PATH=/usr/local/bin:/usr/bin:/bin \
    DISPLAY=:99 LANG=en_US.UTF-8 GITHUB_TOKEN="${GITHUB_TOKEN:-}" bash -c "
        export XDG_RUNTIME_DIR=/tmp/xdg-alex XDG_SESSION_TYPE=x11 XDG_CURRENT_DESKTOP=KDE KDE_FULL_SESSION=true KDE_SESSION_VERSION=6 QT_QPA_PLATFORM=xcb QT_QPA_PLATFORMTHEME=kde XDG_MENU_PREFIX=plasma-
        mkdir -p -m 700 \$XDG_RUNTIME_DIR
        . /etc/xdg/plasma-workspace/env/fendaros-app-names.sh
        exec dbus-run-session -- bash '$HERE/preview-steps.sh' '$OUT'
    "
ls -la "$OUT"
