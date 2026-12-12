#!/bin/bash
# Join the FendarOS update source (for FendarOS systems installed before it
# existed). Adds FendarOS's signing key and update source, then installs the
# "fendaros" package, which keeps FendarOS up to date from now on.
#   curl -fsSL https://raw.githubusercontent.com/ABdullahMuhammad18/FendarOS/apt/join.sh | sudo bash
set -Eeuo pipefail
BASE=https://raw.githubusercontent.com/ABdullahMuhammad18/FendarOS/apt
[[ $EUID -eq 0 ]] || { echo "Run with sudo." >&2; exit 1; }
# shellcheck disable=SC1091
. /etc/os-release
[[ "${VERSION_CODENAME:-}" == trixie ]] || { echo "This is for FendarOS (Debian 13)." >&2; exit 1; }
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
curl -fsSL "$BASE/key/fendaros-archive-keyring.asc" -o "$tmp/key.asc"
gpg --batch --dearmor -o "$tmp/key.gpg" "$tmp/key.asc"
echo "FendarOS signing key: $(curl -fsSL "$BASE/key/fingerprint")"
install -D -m 644 "$tmp/key.gpg" /usr/share/keyrings/fendaros-archive-keyring.gpg
curl -fsSL "$BASE/fendaros.sources" -o /etc/apt/sources.list.d/fendaros.sources
chmod 644 /etc/apt/sources.list.d/fendaros.sources
apt-get update
DEBIAN_FRONTEND=noninteractive apt-get install -y fendaros
echo "Done: FendarOS updates now come through App Store > Updates."
