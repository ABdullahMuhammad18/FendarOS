#!/usr/bin/env bash
# Build the FendarOS installer ISO with Debian's live-build.
#
# Run on Debian 13, or in a privileged debian:trixie container (that is what GitHub Actions does):
#   sudo ./build-iso.sh
# Result: output/FendarOS-<version>-amd64.iso and output/SHA256SUMS
# Needs about 30 GB free disk space and a fast internet connection; takes 1-2 hours.
set -Eeuo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
FENDAROS_VERSION="$(tr -d '[:space:]' < "$ROOT/VERSION")"
BUILD="$ROOT/build"
OUT="$ROOT/output"
ISO="FendarOS-${FENDAROS_VERSION}-amd64.iso"

if [[ $EUID -ne 0 ]]; then exec sudo -E "$0" "$@"; fi

host="$(. /etc/os-release && echo "${VERSION_CODENAME:-}|${PRETTY_NAME:-unknown}")"
[[ "${host%%|*}" == trixie ]] || echo "Warning: building on ${host#*|}; Debian 13 is what is tested." >&2

need=(live-build debootstrap xorriso squashfs-tools dosfstools mtools rsync apt-utils ca-certificates git)
missing=()
for p in "${need[@]}"; do dpkg-query -W -f='${Status}' "$p" 2>/dev/null | grep -q 'install ok installed' || missing+=("$p"); done
if ((${#missing[@]})); then
    apt-get update
    DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends "${missing[@]}"
fi

free_gb=$(( $(df --output=avail -k "$ROOT" | tail -1) / 1024 / 1024 ))
(( free_gb >= 25 )) || echo "Warning: only ${free_gb} GB free; the build needs about 30 GB." >&2

echo "==> Preparing build directory"
if [[ -d "$BUILD" ]]; then
    (cd "$BUILD" && { lb clean --purge >/dev/null 2>&1 || true; })
    rm -rf "$BUILD"
fi
mkdir -p "$BUILD" "$OUT"
cp -a "$ROOT/iso/." "$BUILD/"
payload="$BUILD/config/includes.chroot_after_packages/usr/lib/fendaros"
mkdir -p "$payload"
cp -a "$ROOT/fendaros/." "$payload/"
chmod -R u+rwX,go+rX,go-w "$payload"
# The "fendaros" package (built by packaging/build-deb.sh), if there is one:
# installed by a hook so the live system and installs get FendarOS updates.
if compgen -G "$OUT/deb/fendaros_*.deb" >/dev/null; then
    mkdir -p "$BUILD/config/includes.chroot_after_packages/usr/lib/fendaros-package"
    cp "$OUT"/deb/fendaros_*.deb "$BUILD/config/includes.chroot_after_packages/usr/lib/fendaros-package/"
    echo "==> Including $(basename "$OUT"/deb/fendaros_*.deb)"
fi

cd "$BUILD"
echo "==> Configuring live-build"
lb config
echo "==> Building FendarOS ${FENDAROS_VERSION} (this takes a while)"
lb build 2>&1 | tee "$OUT/build.log"

found="$(find "$BUILD" -maxdepth 1 -name '*.iso' -print -quit)"
[[ -n "$found" ]] || { echo "No ISO was produced; see $OUT/build.log" >&2; exit 1; }
mv -f "$found" "$OUT/$ISO"
(cd "$OUT" && sha256sum "$ISO" > SHA256SUMS)
[[ -n "${SUDO_UID:-}" ]] && chown "${SUDO_UID}:${SUDO_GID:-$SUDO_UID}" "$OUT"/*
echo "==> Done: $OUT/$ISO ($(du -h "$OUT/$ISO" | cut -f1))"
