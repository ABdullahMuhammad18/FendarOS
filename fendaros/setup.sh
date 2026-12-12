#!/usr/bin/env bash
# FendarOS setup: turns Debian 13 "trixie" into FendarOS.
#
#   sudo ./setup.sh                 on an installed Debian 13 system
#   ./setup.sh --chroot             inside the live-build chroot while building the ISO
#
# Options:
#   --chroot        no running system: write config instead of starting services (ISO build)
#   --update        re-apply FendarOS's files and settings only, no downloads
#                   (run by the "fendaros" package after an update)
#   --strict        stop on any failure, including optional parts (used by the ISO build)
#   --no-face       skip face unlock (Howdy)
#   --no-windows    skip Wine (Windows apps)
#   --no-vm         skip virtual machines and containers
#   --light         make the light theme the default instead of dark
#   --user NAME     the person who will use this PC (default: whoever ran sudo)
#   -h, --help      show this help
set -Eeuo pipefail
shopt -s nullglob

FENDAROS_VERSION="1.0"
HERE="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
PKG_DIR="$HERE/packages"
FILES_DIR="$HERE/files"
LOG=/var/log/fendaros-setup.log
APT_SOURCES_LIST="${APT_SOURCES_LIST:-/etc/apt/sources.list}"
APT_SOURCES_DIR="${APT_SOURCES_DIR:-/etc/apt/sources.list.d}"

# Pinned third-party sources (the commit/hash pins the exact content).
MACTAHOE_REPO="https://github.com/vinceliuice/MacTahoe-kde.git"
MACTAHOE_COMMIT="cbf6a1f71b591d143184855d62f6272ce533e7c3"
HOWDY_REPO="https://github.com/boltgolt/howdy.git"
HOWDY_TAG="v3.0.2"
HOWDY_COMMIT="a8a3b29c53c430f6ffdbf6cc742be5eac325b94e"
IREMITTER_VERSION="7.0.0"
IREMITTER_URL="https://github.com/EmixamPP/linux-enable-ir-emitter/releases/download/${IREMITTER_VERSION}/linux-enable-ir-emitter-${IREMITTER_VERSION}-release-x86-64.tar.gz"
IREMITTER_SHA256="b5ea03b8a058b4d028d7c54dbd307b4bac2159a32cd2999da06cadc692907375"

CHROOT=0
UPDATE=0
STRICT=0
WANT_FACE=1
WANT_WINDOWS=1
WANT_VM=1
VARIANT=dark
TARGET_USER="${SUDO_USER:-}"
WORK=""

usage() { sed -n '2,17p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; }

while (($#)); do
    case "$1" in
        --chroot) CHROOT=1 ;;
        --update) UPDATE=1 ;;
        --strict) STRICT=1 ;;
        --no-face) WANT_FACE=0 ;;
        --no-windows) WANT_WINDOWS=0 ;;
        --no-vm) WANT_VM=0 ;;
        --light) VARIANT=light ;;
        --user) TARGET_USER="${2:?--user needs a name}"; shift ;;
        -h|--help) usage; exit 0 ;;
        *) echo "Unknown option: $1 (try --help)" >&2; exit 2 ;;
    esac
    shift
done

# ------------------------------------------------------------------ output
if [[ -t 1 ]]; then B=$'\e[1m'; G=$'\e[32m'; Y=$'\e[33m'; R=$'\e[31m'; C=$'\e[36m'; N=$'\e[0m'; else B='' G='' Y='' R='' C='' N=''; fi
step() { printf '\n%s==> %s%s\n' "$C$B" "$*" "$N"; }
ok()   { printf '%s  ✓ %s%s\n' "$G" "$*" "$N"; }
warn() { printf '%s  ! %s%s\n' "$Y" "$*" "$N" >&2; [[ -n "$WORK" ]] && printf '%s\n' "$*" >> "$WORK/warnings"; return 0; }
die()  { printf '%s  ✗ %s%s\n' "$R" "$*" "$N" >&2; exit 1; }

on_error() {
    local code=$? line=${BASH_LINENO[0]}
    printf '%s  ✗ Setup stopped (line %s, exit code %s). Full log: %s%s\n' "$R" "$line" "$code" "$LOG" "$N" >&2
}
trap on_error ERR
cleanup() { [[ -n "$WORK" && -d "$WORK" ]] && rm -rf "$WORK"; return 0; }
trap cleanup EXIT

# Run an optional part: in --strict mode a failure stops everything,
# otherwise it is reported at the end and the rest of the setup continues.
optional() {
    local name="$1"; shift
    if [[ $STRICT -eq 1 ]]; then "$@"; return; fi
    set +e
    ( set -Eeuo pipefail; trap - ERR; "$@" )
    local rc=$?
    set -e
    if [[ $rc -ne 0 ]]; then warn "$name did not finish (exit $rc). Everything else is fine; see $LOG and run setup again later to retry."; fi
    return 0
}

export DEBIAN_FRONTEND=noninteractive
APT=(apt-get -y -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold)

# ------------------------------------------------------------------ checks
preflight() {
    step "Checking this computer"
    [[ $EUID -eq 0 ]] || die "Run as root: sudo $0"
    [[ -r /etc/os-release ]] || die "/etc/os-release missing; this is not Debian 13."
    # shellcheck disable=SC1091
    . /etc/os-release
    [[ "${ID:-}" == debian && "${VERSION_CODENAME:-}" == trixie ]] \
        || die "FendarOS needs Debian 13 (trixie). This system is: ${PRETTY_NAME:-unknown}."
    [[ "$(dpkg --print-architecture)" == amd64 ]] || die "FendarOS needs a 64-bit Intel/AMD PC (amd64)."
    if [[ $CHROOT -eq 0 ]]; then
        local free_gb
        free_gb=$(( $(df --output=avail -k / | tail -1) / 1024 / 1024 ))
        (( free_gb >= 12 )) || die "Only ${free_gb} GB free on /. FendarOS needs at least 12 GB free."
        if [[ -z "$TARGET_USER" ]]; then
            TARGET_USER="$(awk -F: '$3>=1000 && $3<60000 {print $1; exit}' /etc/passwd)"
        fi
        if [[ -n "$TARGET_USER" ]] && ! id "$TARGET_USER" >/dev/null 2>&1; then
            die "User '$TARGET_USER' does not exist."
        fi
        getent hosts deb.debian.org >/dev/null 2>&1 || die "No internet connection (cannot reach deb.debian.org)."
    fi
    WORK="$(mktemp -d /tmp/fendaros.XXXXXX)"
    ok "Debian 13 (trixie), amd64${TARGET_USER:+, user: $TARGET_USER}"
}

# ------------------------------------------------------------------ apt sources
# Make sure every Debian source line carries main, contrib, non-free and non-free-firmware.
fix_sources_files() {
    local f tmp
    if [[ -f "$APT_SOURCES_LIST" ]]; then
        tmp="$(mktemp)"
        awk '
        /^[[:space:]]*deb(-src)?[[:space:]]+cdrom:/ { print "# (turned off by FendarOS setup, installs come from the internet) " $0; next }
        /^[[:space:]]*deb(-src)?[[:space:]]/ && /debian/ {
            n = split($0, t, /[[:space:]]+/); out = ""; i = 1
            while (i <= n && t[i] == "") i++
            out = t[i]; i++                                   # deb / deb-src
            if (t[i] ~ /^\[/) { while (i <= n && t[i] !~ /\]$/) { out = out " " t[i]; i++ } out = out " " t[i]; i++ }
            out = out " " t[i] " " t[i+1]; i += 2             # uri suite
            delete have; for (; i <= n; i++) if (t[i] != "") { have[t[i]] = 1; out = out " " t[i] }
            split("main contrib non-free non-free-firmware", want, " ")
            for (k = 1; k <= 4; k++) if (!(want[k] in have)) out = out " " want[k]
            print out; next
        }
        { print }' "$APT_SOURCES_LIST" > "$tmp"
        cat "$tmp" > "$APT_SOURCES_LIST"
        rm -f "$tmp"
    fi
    for f in "$APT_SOURCES_DIR"/*.sources; do
        grep -qi 'debian' "$f" || continue
        tmp="$(mktemp)"
        awk '
        /^Components:/ {
            delete have; out = "Components:"
            for (i = 2; i <= NF; i++) { have[$i] = 1; out = out " " $i }
            split("main contrib non-free non-free-firmware", want, " ")
            for (k = 1; k <= 4; k++) if (!(want[k] in have)) out = out " " want[k]
            print out; next
        }
        { print }' "$f" > "$tmp"
        cat "$tmp" > "$f"
        rm -f "$tmp"
    done
    # Installed from a DVD without a network mirror? Then add Debian's servers.
    if ! grep -qsE '^[[:space:]]*(deb|URIs:)[[:space:]].*(deb|security)\.debian\.org' "$APT_SOURCES_LIST" "$APT_SOURCES_DIR"/*.list "$APT_SOURCES_DIR"/*.sources; then
        cat >> "$APT_SOURCES_LIST" <<'EOF'
deb http://deb.debian.org/debian trixie main contrib non-free non-free-firmware
deb http://deb.debian.org/debian trixie-updates main contrib non-free non-free-firmware
deb http://security.debian.org/debian-security trixie-security main contrib non-free non-free-firmware
EOF
    fi
}

fix_sources() {
    step "Enabling Debian's contrib and non-free sections"
    fix_sources_files
    if [[ $WANT_WINDOWS -eq 1 ]] && ! dpkg --print-foreign-architectures | grep -qx i386; then
        dpkg --add-architecture i386
        ok "Added 32-bit (i386) packages for Windows apps"
    fi
    "${APT[@]}" update
    ok "Package sources ready"
}

# ------------------------------------------------------------------ packages
# Install a list file. Unknown names are skipped (and reported); names marked
# with ! are critical and stop the setup if Debian does not have them.
install_list() {
    local list="$PKG_DIR/$1.list" line name critical
    local -a want=() missing_critical=()
    [[ -f "$list" ]] || die "Missing package list $list"
    while IFS= read -r line || [[ -n "$line" ]]; do
        line="${line%%#*}"; line="${line//[[:space:]]/}"
        [[ -z "$line" ]] && continue
        critical=0
        if [[ "$line" == !* ]]; then critical=1; line="${line#!}"; fi
        name="$line"
        if apt-cache show "$name" >/dev/null 2>&1; then
            want+=("$name")
        elif [[ $critical -eq 1 ]]; then
            missing_critical+=("$name")
        else
            printf '%s\n' "$name" >> "$WORK/skipped"
        fi
    done < "$list"
    if ((${#missing_critical[@]})); then
        die "Debian does not offer these required packages: ${missing_critical[*]}"
    fi
    if ((${#want[@]})); then
        "${APT[@]}" install "${want[@]}"
    fi
    ok "$1: ${#want[@]} packages"
}

install_packages() {
    step "Installing the desktop and apps (this is the long part)"
    # If another desktop (e.g. GNOME) is installed, make SDDM the login screen.
    echo "sddm shared/default-x-display-manager select sddm" | debconf-set-selections
    install_list desktop
    if [[ $CHROOT -eq 1 ]] || grep -qi 'GenuineIntel' /proc/cpuinfo || lspci 2>/dev/null | grep -qi 'VGA.*Intel'; then
        install_list intel
    fi
    if [[ $CHROOT -eq 1 ]]; then
        install_list hardware
        install_list live
    fi
    install_list security
    install_list apps
    # plasma-welcome would greet people with KDE's tour; FendarOS has its own welcome.
    if dpkg -s plasma-welcome >/dev/null 2>&1; then "${APT[@]}" purge plasma-welcome; fi
}

# ------------------------------------------------------------------ theme
install_mactahoe() {
    step "Installing the glass theme (blur, traffic-light window buttons)"
    command -v git >/dev/null || "${APT[@]}" install git
    local d="$WORK/MacTahoe-kde"
    git init -q "$d"
    git -C "$d" remote add origin "$MACTAHOE_REPO"
    local try
    for try in 1 2 3 4; do
        git -C "$d" fetch -q --depth 1 origin "$MACTAHOE_COMMIT" && break
        [[ $try -lt 4 ]] || die "Could not download the glass theme from GitHub (check the internet connection)"
        warn "Download from GitHub failed, trying again in $((try * 15)) seconds"
        sleep $((try * 15))
    done
    git -C "$d" checkout -q FETCH_HEAD
    [[ "$(git -C "$d" rev-parse HEAD)" == "$MACTAHOE_COMMIT" ]] || die "MacTahoe-kde commit mismatch"
    # Installs Plasma style, colors, Kvantum and Aurorae themes into /usr/share (needs root).
    (cd "$d" && HOME=/root bash ./install.sh)
    # Keep the FendarOS wallpaper as the only default one.
    rm -rf /usr/share/wallpapers/MacTahoe /usr/share/wallpapers/MacTahoe-Light /usr/share/wallpapers/MacTahoe-Dark
    local rc
    for rc in /usr/share/plasma/desktoptheme/MacTahoe-*/plasmarc; do
        sed -i 's/^defaultWallpaperTheme=.*/defaultWallpaperTheme=FendarOS/; s/^defaultFileSuffix=.*/defaultFileSuffix=.jpg/' "$rc"
    done
    [[ -d /usr/share/aurorae/themes/MacTahoe-Dark ]] || die "Theme install did not create the window decorations"
    # FendarOS violet instead of the theme's blue for selections, focus and highlights.
    local f
    for f in /usr/share/color-schemes/MacTahoeDark.colors /usr/share/color-schemes/MacTahoeLight.colors; do
        [[ -f "$f" ]] && sed -i -e 's/49,91,239/139,92,246/g' -e 's/79,127,239/167,139,250/g' -e 's/130,156,239/196,181,253/g' "$f"
    done
    find /usr/share/Kvantum -maxdepth 2 -path '*MacTahoe*' \( -name '*.svg' -o -name '*.kvconfig' \) -print0 2>/dev/null \
        | xargs -0 -r sed -i -e 's/#315[bB][eE][fF]/#8b5cf6/g' -e 's/#[aA]0[bB]4[fF]8/#a78bfa/g' -e 's/#3484[eE]2/#8b5cf6/g'
    ok "Glass theme installed"
}

install_files() {
    step "Installing FendarOS files (look and feel, boot screen, login screen, tools)"
    cp -a --no-preserve=ownership "$FILES_DIR/." /
    chmod 0755 /usr/local/bin/fendaros-* /usr/local/sbin/fendaros-* /usr/local/lib/fendaros/welcome-basic
    # Light or dark default
    if [[ $VARIANT == light ]]; then
        sed -i -e 's/^ColorScheme=MacTahoeDark/ColorScheme=MacTahoeLight/' \
               -e 's/^widgetStyle=kvantum-dark/widgetStyle=kvantum/' \
               -e 's/^Theme=Papirus-Dark/Theme=Papirus-Light/' /etc/xdg/kdeglobals
        sed -i 's/^name=MacTahoe-Dark/name=MacTahoe-Light/' /etc/xdg/plasmarc
        sed -i 's/__aurorae__svg__MacTahoe-Dark/__aurorae__svg__MacTahoe-Light/' /etc/xdg/kwinrc
        sed -i 's/^theme=MacTahoeDark/theme=MacTahoe/' /etc/skel/.config/Kvantum/kvantum.kvconfig
    fi
    # Remove the old copy of this setup and store the current one, so the
    # fendaros-* tools can re-apply settings later.
    if [[ "$HERE" != /usr/lib/fendaros ]]; then
        rm -rf /usr/lib/fendaros
        mkdir -p /usr/lib/fendaros
        cp -a --no-preserve=ownership "$HERE/." /usr/lib/fendaros/
    fi
    local build=""
    [[ -s "$HERE/BUILD" ]] && build="$(tr -dc '0-9' < "$HERE/BUILD")"
    printf 'NAME="FendarOS"\nVERSION="%s"\nBUILD="%s"\nBASE="Debian 13 (trixie)"\nVARIANT="%s"\n' "$FENDAROS_VERSION" "$build" "$VARIANT" > /etc/fendaros-release
    # Keep the boot loader folder named "debian" (Secure Boot) once the system is called FendarOS.
    if [[ -f /etc/default/grub ]]; then sed -i 's/^GRUB_DISTRIBUTOR=.*/GRUB_DISTRIBUTOR=Debian/' /etc/default/grub; fi
    /usr/local/sbin/fendaros-os-release
    /usr/local/sbin/fendaros-app-names
    # FendarOS lock screen and login screen
    /usr/local/sbin/fendaros-greeters
    # Fingerprint unlock on the lock screen only where pam_fprintd exists
    if ! ls /usr/lib/*/security/pam_fprintd.so /lib/*/security/pam_fprintd.so >/dev/null 2>&1; then
        sed -i 's/^auth     required   pam_fprintd.so/auth     required   pam_deny.so/' /etc/pam.d/kde-fingerprint
    fi
    systemctl enable fendaros-auth-hints.service >/dev/null 2>&1 || true
    update-desktop-database -q /usr/share/applications 2>/dev/null || true
    gtk-update-icon-cache -q -f /usr/share/icons/hicolor 2>/dev/null || true
    ok "Files installed"
}

# Write the full colour scheme into the system-wide defaults. KDE apps take their
# colours from these entries (the scheme's name alone is not enough), so without
# them new accounts would get light panels inside dark apps.
apply_default_colors() {
    local scheme=MacTahoeDark f
    [[ $VARIANT == light ]] && scheme=MacTahoeLight
    f="/usr/share/color-schemes/$scheme.colors"
    [[ -f "$f" ]] || die "Colour scheme $f is missing"
    sed -i '/^# --- FendarOS colours/,$d' /etc/xdg/kdeglobals
    {
        echo "# --- FendarOS colours ($scheme), copied from $f ---"
        awk '/^\[/{keep = ($0 != "[General]")} keep' "$f"
    } >> /etc/xdg/kdeglobals
    ok "Colour scheme $scheme set for every account"
}

setup_boot() {
    step "Setting up the start-up and shutdown screens and the boot menu"
    # Draw the start-up and shutdown screens for this PC (its screen size and
    # language, and its firmware's own start-up logo). An image build must not
    # pick up the build machine's logo: there, none (the installed PC adds its
    # own at its first start, see fendaros-boot-ok.service).
    local logo=auto
    [[ $CHROOT -eq 1 ]] && logo=none
    if ! /usr/local/sbin/fendaros-boot-screens generate --firmware-logo "$logo" >/dev/null; then
        warn "The start-up screen could not be drawn; keeping the previous one."
    fi
    if [[ -f /usr/share/plymouth/themes/fendaros/fendaros.plymouth ]]; then
        plymouth-set-default-theme fendaros
    fi
    # Show it at once (straight after the firmware's logo), and wait up to 8 s
    # for the graphics driver.
    local conf=/etc/plymouth/plymouthd.conf kv
    mkdir -p /etc/plymouth
    [[ -f $conf ]] || printf '[Daemon]\nTheme=fendaros\n' > "$conf"
    grep -q '^\[Daemon\]' "$conf" || printf '[Daemon]\n' >> "$conf"
    for kv in ShowDelay=0 DeviceTimeout=8; do
        if grep -q "^${kv%%=*}=" "$conf"; then sed -i "s/^${kv%%=*}=.*/$kv/" "$conf"; else sed -i "/^\[Daemon\]/a $kv" "$conf"; fi
    done
    # boot-ok: no boot menu next time, screen settings; sync: auto-login welcome
    [[ $CHROOT -eq 1 ]] || systemctl daemon-reload >/dev/null 2>&1 || true
    systemctl enable fendaros-boot-ok.service fendaros-boot-screens.path >/dev/null 2>&1 || true
    /usr/local/sbin/fendaros-boot-screens sync || warn "The login screen hand-off could not be set up."
    chmod 0755 /etc/grub.d/05_fendaros_recovery /etc/grub.d/42_fendaros_undo /etc/initramfs-tools/hooks/fendaros-fonts 2>/dev/null || true
    # Restore points before updates (Timeshift), and "Undo the last update" in
    # the boot menu. The first one is made by a timer, 20 minutes after start-up
    # and only on mains power, never at start-up or during an update (in 1.0.34
    # it ran at start-up and kept the disk so busy the login screen took minutes).
    systemctl disable fendaros-restore-points.service >/dev/null 2>&1 || true
    systemctl enable fendaros-restore-points.timer >/dev/null 2>&1 || true
    if [[ $CHROOT -eq 0 ]]; then
        systemctl stop fendaros-restore-points.service >/dev/null 2>&1 || true
        systemctl start fendaros-restore-points.timer >/dev/null 2>&1 || true
    fi
    # GRUB reads its theme before the root filesystem is mounted, so it lives in /boot.
    mkdir -p /boot/grub/themes
    rm -rf /boot/grub/themes/fendaros
    cp -a /usr/share/fendaros/grub /boot/grub/themes/fendaros
    # Rebuild the boot image so it contains the new animation (only if a kernel is
    # installed, and on updates only if the animation changed).
    local sum
    sum="$(find /usr/share/plymouth/themes/fendaros -type f -print0 | sort -z | xargs -0 sha256sum | sha256sum | cut -d' ' -f1)"
    if compgen -G "/boot/vmlinuz-*" >/dev/null; then
        if [[ $UPDATE -eq 0 || "$sum" != "$(cat /var/lib/fendaros/plymouth.sha256 2>/dev/null)" ]]; then
            update-initramfs -u -k all
        fi
    fi
    mkdir -p /var/lib/fendaros && echo "$sum" > /var/lib/fendaros/plymouth.sha256
    # The installed system's GRUB menu is written by the installer (ISO) or here.
    if [[ $CHROOT -eq 0 ]] && command -v update-grub >/dev/null && [[ -d /boot/grub ]]; then update-grub; fi
    ok "Start-up and shutdown screens: FendarOS"
}

setup_login() {
    step "Setting up the login screen"
    mkdir -p /etc/sddm.conf.d
    # sddm.conf.d file and breeze theme.conf.user come from files/; just make sure SDDM starts.
    echo /usr/bin/sddm > /etc/X11/default-display-manager
    # --force replaces an existing display-manager.service link (e.g. to gdm3).
    systemctl enable --force sddm.service >/dev/null
    systemctl set-default graphical.target >/dev/null
    if [[ $CHROOT -eq 0 && -n "$TARGET_USER" ]]; then
        # Pre-select this user and the Plasma (Wayland) session on the login screen.
        mkdir -p /var/lib/sddm
        printf '[Last]\nSession=/usr/share/wayland-sessions/plasma.desktop\nUser=%s\n' "$TARGET_USER" > /var/lib/sddm/state.conf
        chown sddm:sddm /var/lib/sddm/state.conf 2>/dev/null || true
    fi
    ok "Login screen: SDDM with the FendarOS background"
}

# ------------------------------------------------------------------ performance
setup_performance() {
    step "Tuning for a light, smooth system"
    cat > /etc/default/zramswap <<'EOF'
# FendarOS: compressed swap in RAM keeps the desktop responsive when memory is tight.
ALGO=zstd
PERCENT=50
PRIORITY=100
EOF
    systemctl enable zramswap.service >/dev/null 2>&1 || true
    # The clock: set from the internet, and the PC's hardware clock kept in UTC.
    # (Windows keeps local time there; read as UTC, the clock is hours behind and
    # signed updates are refused as "Not live until ...".)
    systemctl enable systemd-timesyncd.service >/dev/null 2>&1 || true
    chmod 0755 /etc/NetworkManager/dispatcher.d/90-fendaros-timezone 2>/dev/null || true
    if [[ $CHROOT -eq 0 ]]; then
        timedatectl set-local-rtc 0 >/dev/null 2>&1 || true
        timedatectl set-ntp true >/dev/null 2>&1 || true
        # automatic time zone (on unless turned off): look it up now, in the background
        ( /usr/local/sbin/fendaros-timezone check --force >/dev/null 2>&1 & )
    fi
    systemctl enable fstrim.timer >/dev/null 2>&1 || true
    if systemctl list-unit-files thermald.service >/dev/null 2>&1; then systemctl enable thermald.service >/dev/null 2>&1 || true; fi
    ok "zram swap, SSD trim, thermal control, clock and time zone set automatically"
}

# ------------------------------------------------------------------ security
setup_security() {
    step "Turning on the security layers"
    # Firewall: block everything coming in, allow everything going out.
    sed -i 's/^DEFAULT_INPUT_POLICY=.*/DEFAULT_INPUT_POLICY="DROP"/; s/^DEFAULT_OUTPUT_POLICY=.*/DEFAULT_OUTPUT_POLICY="ACCEPT"/; s/^DEFAULT_FORWARD_POLICY=.*/DEFAULT_FORWARD_POLICY="DROP"/' /etc/default/ufw
    sed -i 's/^ENABLED=.*/ENABLED=yes/' /etc/ufw/ufw.conf
    systemctl enable ufw.service >/dev/null 2>&1 || true
    if [[ $CHROOT -eq 0 ]]; then
        ufw --force enable >/dev/null || warn "The firewall will switch on at the next restart (could not start it now)."
    fi
    # Automatic security updates.
    cat > /etc/apt/apt.conf.d/20auto-upgrades <<'EOF'
APT::Periodic::Update-Package-Lists "1";
APT::Periodic::Unattended-Upgrade "1";
APT::Periodic::AutocleanInterval "7";
EOF
    # AppArmor is on in Debian's kernel; make sure the service loads profiles.
    systemctl enable apparmor.service >/dev/null 2>&1 || true
    # Sharing features (Nearby Share, Screen Mirroring, Phone Link) reachable from
    # the local network only; set up at start-up, as ufw cannot run in an image build.
    systemctl enable fendaros-firewall.service >/dev/null 2>&1 || true
    if [[ $CHROOT -eq 0 ]]; then /usr/local/sbin/fendaros-firewall || true; fi
    # Battery protection and sleep-then-hibernate where the PC supports them.
    systemctl enable fendaros-power.service >/dev/null 2>&1 || true
    # The signed FendarOS update source (from the fendaros package), switched on at start-up.
    systemctl enable fendaros-updates-source.service >/dev/null 2>&1 || true
    # For every account: Auto dark mode, pop-ups about updates, and birthdays.
    systemctl --global enable fendaros-auto-theme.timer fendaros-update-notify.timer fendaros-birthday.timer fendaros-session-watch.service >/dev/null 2>&1 || true
    # Kernel and network hardening (files/etc/sysctl.d/90-fendaros.conf).
    if [[ $CHROOT -eq 0 ]]; then sysctl --system >/dev/null 2>&1 || true; fi
    ok "Firewall on, AppArmor on, kernel hardening, automatic security updates"
}

# ------------------------------------------------------------------ Windows apps
setup_windows() {
    step "Adding Windows app support (Wine)"
    install_list windows
    # Flathub, so Bottles (sandboxed Windows apps) and other apps install in one click.
    flatpak remote-add --if-not-exists --system flathub https://dl.flathub.org/repo/flathub.flatpakrepo
    ok "Wine installed; .exe and .msi files open with Wine; Bottles is one click away in FendarOS Welcome"
}

# ------------------------------------------------------------------ VMs and containers
setup_vm() {
    step "Adding isolated spaces (virtual machines and containers)"
    install_list vm
    # Start the default NAT network automatically, so new VMs get internet.
    if [[ -f /etc/libvirt/qemu/networks/default.xml ]]; then
        mkdir -p /etc/libvirt/qemu/networks/autostart
        ln -sf ../default.xml /etc/libvirt/qemu/networks/autostart/default.xml
    fi
    systemctl enable libvirtd.service >/dev/null 2>&1 || true
    if [[ -n "$TARGET_USER" ]]; then
        local g
        for g in libvirt kvm; do
            if getent group "$g" >/dev/null; then usermod -aG "$g" "$TARGET_USER"; fi
        done
    fi
    ok "Virtual Machine Manager (Windows 11 ready: TPM + Secure Boot firmware), Distrobox containers"
}

# ------------------------------------------------------------------ face unlock
setup_face() {
    step "Adding face unlock (Howdy, like Windows Hello)"
    install_list face
    local src="$WORK/howdy"
    git clone -q --depth 1 --branch "$HOWDY_TAG" "$HOWDY_REPO" "$src"
    [[ "$(git -C "$src" rev-parse HEAD)" == "$HOWDY_COMMIT" ]] || die "Howdy $HOWDY_TAG does not match the pinned commit"
    (
        cd "$src/howdy"
        # Builds the howdy .deb from the tagged release source.
        dpkg-buildpackage -b -us -uc >"$WORK/howdy-build.log" 2>&1 || { tail -40 "$WORK/howdy-build.log"; exit 1; }
    )
    local deb
    deb="$(find "$src" -maxdepth 1 -name 'howdy_*_amd64.deb' | head -1)"
    [[ -n "$deb" ]] || die "Howdy package was not built"
    install -d /usr/lib/fendaros/debs
    rm -f /usr/lib/fendaros/debs/howdy_*.deb
    cp "$deb" /usr/lib/fendaros/debs/
    if [[ $CHROOT -eq 1 ]]; then
        # Howdy's installer compiles dlib (the face engine) tuned to the CPU it runs on.
        # Built here it would be tuned to the build server, so on the ISO it is only
        # prepared; 'fendaros-face setup' installs it on the user's own PC.
        ok "Howdy $HOWDY_TAG prepared (installed on first face unlock setup)"
    else
        # Compiles dlib for this PC; this takes several minutes.
        "${APT[@]}" install "$deb"
        /usr/local/bin/fendaros-face _after-install
    fi

    # IR emitter helper: many Windows Hello cameras need it to light up their IR LEDs on Linux.
    local tgz="$WORK/ir.tar.gz"
    curl -fsSL --retry 3 -o "$tgz" "$IREMITTER_URL"
    echo "$IREMITTER_SHA256  $tgz" | sha256sum -c --quiet -
    tar -C /usr/local/bin --no-same-owner -xzf "$tgz" linux-enable-ir-emitter
    chmod 0755 /usr/local/bin/linux-enable-ir-emitter
    ok "Face unlock ready. Turn it on with: FendarOS Welcome → Face unlock"
}

# ------------------------------------------------------------------ live ISO extras
setup_live() {
    step "Setting up the installer for the live ISO"
    install -d /etc/calamares/branding/fendaros
    cp -a "$HERE/calamares/branding/fendaros/." /etc/calamares/branding/fendaros/
    cp -a "$HERE/calamares/etc/." /etc/calamares/
    install -m 0755 "$HERE/calamares/helpers/calamares-sources-final" /usr/share/calamares/helpers/calamares-sources-final
    sed -i 's/^branding:.*/branding: fendaros/' /etc/calamares/settings.conf
    # The live user may use virtual machines without a password prompt.
    mkdir -p /etc/live/config.conf.d
    printf '%s\n' 'LIVE_USER_FULLNAME="FendarOS Live"' \
        'LIVE_USER_DEFAULT_GROUPS="audio cdrom dip floppy video plugdev netdev powerdev scanner bluetooth debian-tor libvirt kvm"' \
        > /etc/live/config.conf.d/10-fendaros.conf
    # Rename the installer launcher.
    if [[ -f /usr/share/applications/calamares-install-debian.desktop ]]; then
        sed -i -e 's/^Name=.*/Name=Install FendarOS/' -e 's/^Comment=.*/Comment=Install FendarOS on this computer/' \
               -e 's/^Icon=.*/Icon=system-installer/' /usr/share/applications/calamares-install-debian.desktop
    fi
    # Offer a swap partition big enough to hibernate (as large as the RAM), so
    # "sleep, then hibernate" can save the battery completely. People can still
    # choose another option on the disk page.
    local pc=/etc/calamares/modules/partition.conf
    # Debian keeps the disk page's settings in /usr/share; a copy in /etc wins.
    if [[ ! -f "$pc" ]]; then
        install -d /etc/calamares/modules
        if [[ -f /usr/share/calamares/modules/partition.conf ]]; then
            cp /usr/share/calamares/modules/partition.conf "$pc"
        else
            printf '%s\n' '---' 'efiSystemPartition: "/boot/efi"' 'userSwapChoices:' '    - none' '    - small' \
                '    - suspend' '    - file' > "$pc"
        fi
    fi
    if [[ -f "$pc" ]]; then
        if grep -q '^initialSwapChoice:' "$pc"; then
            sed -i 's/^initialSwapChoice:.*/initialSwapChoice: suspend/' "$pc"
        else
            printf '\ninitialSwapChoice: suspend\n' >> "$pc"
        fi
        if grep -q '^userSwapChoices:' "$pc" && ! awk '/^userSwapChoices:/{f=1; next} f && /^[^ \t-]/{f=0} f && /- *suspend/{found=1} END{exit !found}' "$pc"; then
            sed -i '/^userSwapChoices:/a\    - suspend' "$pc"
        fi
        # "Erase disk" makes two partitions, like C: and D: on Windows: the
        # system (/) and Data (/home: your files), so the system can be
        # reinstalled without touching your files. With "Encrypt", both are
        # encrypted with the same password (typed once at start-up).
        if ! grep -q '^partitionLayout:' "$pc"; then
            cat >> "$pc" <<'LAYOUT'

# FendarOS: system and Data (your files) on separate partitions.
partitionLayout:
    - name: "FendarOS"
      filesystem: "unknown"
      mountPoint: "/"
      size: 40%
      minSize: 25G
      maxSize: 120G
    - name: "Data"
      filesystem: "unknown"
      mountPoint: "/home"
      size: 100%
      minSize: 5G
LAYOUT
        fi
    fi
    ok "Installer branded"
}

# ------------------------------------------------------------------ updates
# Installs made with this script (not from the ISO) join the signed FendarOS
# update source here, so later fixes arrive through App Store > Updates.
join_updates() {
    step "Joining FendarOS updates"
    if dpkg -s fendaros >/dev/null 2>&1; then ok "Already receiving FendarOS updates"; return 0; fi
    bash "$HERE/../packaging/join.sh" 2>/dev/null && return 0
    local tmp
    tmp="$(mktemp)"
    curl -fsSL --retry 3 https://raw.githubusercontent.com/ABdullahMuhammad18/FendarOS/apt/join.sh -o "$tmp" \
        || { rm -f "$tmp"; warn "Could not reach the FendarOS update source; run this later: curl -fsSL https://raw.githubusercontent.com/ABdullahMuhammad18/FendarOS/apt/join.sh | sudo bash"; return 0; }
    bash "$tmp" || warn "Joining FendarOS updates did not finish; try again later with the same command."
    rm -f "$tmp"
}

# ------------------------------------------------------------------ user
apply_for_user() {
    if [[ $CHROOT -eq 1 || -z "$TARGET_USER" ]]; then return 0; fi
    step "Preparing $TARGET_USER's account"
    local home
    home="$(getent passwd "$TARGET_USER" | cut -d: -f6)"
    [[ -d "$home" ]] || return 0
    # The theme, panels and dock are applied on this user's next login (once).
    rm -f "$home/.config/fendaros/theme-applied"
    install -d -o "$TARGET_USER" -g "$(id -gn "$TARGET_USER")" "$home/.config/autostart"
    ok "Theme, dock and top bar will be applied at $TARGET_USER's next login"
}

summary() {
    step "Done"
    if [[ -s "$WORK/skipped" ]]; then
        printf '  Not available in Debian right now (skipped, nothing depends on them): %s\n' "$(sort -u "$WORK/skipped" | tr '\n' ' ')"
    fi
    if [[ -s "$WORK/warnings" ]]; then
        printf '%s  Some parts need another try:%s\n' "$Y" "$N"
        sed 's/^/   - /' "$WORK/warnings"
    fi
    if [[ $UPDATE -eq 1 ]]; then
        printf '\n  %sFendarOS is up to date (build %s).%s\n' "$B" "$(cat "$HERE/BUILD" 2>/dev/null || echo "?")" "$N"
    elif [[ $CHROOT -eq 0 ]]; then
        printf '\n  %sFendarOS %s is installed. Restart the computer to see it.%s\n' "$B" "$FENDAROS_VERSION" "$N"
    fi
}

# After an update of the "fendaros" package: files and settings only. Packages
# come with the update itself (as its dependencies); nothing is downloaded here.
update_main() {
    [[ $EUID -eq 0 ]] || die "Run as root: sudo $0 --update"
    mkdir -p "$(dirname "$LOG")"
    exec > >(tee -a "$LOG") 2>&1
    printf '%sFendarOS %s update%s (%s)\n' "$B" "$FENDAROS_VERSION" "$N" "$(date -Is)"
    WORK="$(mktemp -d /tmp/fendaros.XXXXXX)"
    VARIANT="$(sed -n 's/^VARIANT="\{0,1\}\([a-z]*\)"\{0,1\}$/\1/p' /etc/fendaros-release 2>/dev/null)"
    [[ "$VARIANT" == light ]] || VARIANT=dark
    local from
    from="$(sed -n 's/^BUILD="\{0,1\}\([0-9]*\)"\{0,1\}$/\1/p' /etc/fendaros-release 2>/dev/null)"
    install_files
    apply_default_colors
    setup_boot
    setup_performance
    setup_security
    /usr/local/sbin/fendaros-app-names
    # For the "FendarOS updated" pop-up (fendaros-update-notify).
    mkdir -p /var/lib/fendaros
    printf 'from=%s\nto=%s\n' "$from" "$(cat "$HERE/BUILD" 2>/dev/null)" > /var/lib/fendaros/last-update
    tell_users
    summary
}

# Signed-in users: pick up their new timers, and hear about the update now.
tell_users() {
    local u
    for u in $(loginctl list-users --no-legend 2>/dev/null | awk '$1 >= 1000 {print $2}'); do
        systemctl --user -M "$u@" daemon-reload >/dev/null 2>&1 || true
        systemctl --user -M "$u@" start fendaros-auto-theme.timer fendaros-update-notify.timer fendaros-birthday.timer fendaros-session-watch.service >/dev/null 2>&1 || true
        systemctl --user -M "$u@" start --no-block fendaros-update-notify.service >/dev/null 2>&1 || true
    done
}

main() {
    if [[ $UPDATE -eq 1 ]]; then update_main; return; fi
    if [[ $EUID -eq 0 ]]; then
        mkdir -p "$(dirname "$LOG")"
        exec > >(tee -a "$LOG") 2>&1
    fi
    printf '%sFendarOS %s setup%s (%s mode)\n' "$B" "$FENDAROS_VERSION" "$N" "$([[ $CHROOT -eq 1 ]] && echo ISO-build || echo install)"
    preflight
    fix_sources
    install_packages
    install_mactahoe
    install_files
    apply_default_colors
    setup_boot
    setup_login
    setup_performance
    setup_security
    if [[ $WANT_WINDOWS -eq 1 ]]; then optional "Windows app support" setup_windows; fi
    if [[ $WANT_VM -eq 1 ]]; then optional "Virtual machines" setup_vm; fi
    if [[ $WANT_FACE -eq 1 ]]; then optional "Face unlock" setup_face; fi
    if [[ $CHROOT -eq 1 ]]; then setup_live; fi
    /usr/local/sbin/fendaros-app-names   # apps added since the files were installed
    if [[ $CHROOT -eq 0 ]]; then optional "FendarOS updates" join_updates; fi
    apply_for_user
    summary
}

# Run unless sourced by the tests.
if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then main; fi
