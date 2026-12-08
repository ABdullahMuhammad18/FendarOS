#!/usr/bin/env bash
# Unit test: setup.sh adds contrib/non-free/non-free-firmware to every Debian source, once.
set -Eeuo pipefail
cd "$(dirname "$0")/.."
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
mkdir -p "$T/d"
cat > "$T/sources.list" <<'S'
# deb cdrom:[Debian GNU/Linux 13.2.0 _Trixie_]/ trixie main non-free-firmware
deb cdrom:[Debian GNU/Linux 13.2.0 _Trixie_ - Official amd64 DVD Binary-1]/ trixie contrib main non-free-firmware
deb http://deb.debian.org/debian/ trixie main non-free-firmware
deb-src http://deb.debian.org/debian/ trixie main non-free-firmware
deb [arch=amd64 signed-by=/usr/share/keyrings/debian-archive-keyring.gpg] http://security.debian.org/debian-security trixie-security main
deb http://deb.debian.org/debian/ trixie-updates main contrib non-free non-free-firmware
deb https://packages.example.com/repo stable main
S
cat > "$T/d/debian.sources" <<'S'
Types: deb
URIs: https://deb.debian.org/debian
Suites: trixie trixie-updates
Components: main non-free-firmware
Signed-By: /usr/share/keyrings/debian-archive-keyring.gpg

Types: deb
URIs: https://security.debian.org/debian-security
Suites: trixie-security
Components: main
Signed-By: /usr/share/keyrings/debian-archive-keyring.gpg
S
# shellcheck disable=SC1091
export APT_SOURCES_LIST="$T/sources.list" APT_SOURCES_DIR="$T/d"
source fendaros/setup.sh
fix_sources_files
fix_sources_files   # running twice must change nothing more
expect() { grep -qxF -- "$1" "$2" || { echo "FAIL: expected line in $2:"; echo "  $1"; echo "--- got:"; cat "$2"; exit 1; }; }
expect "# deb cdrom:[Debian GNU/Linux 13.2.0 _Trixie_]/ trixie main non-free-firmware" "$T/sources.list"
expect "# (turned off by FendarOS setup, installs come from the internet) deb cdrom:[Debian GNU/Linux 13.2.0 _Trixie_ - Official amd64 DVD Binary-1]/ trixie contrib main non-free-firmware" "$T/sources.list"
expect "deb http://deb.debian.org/debian/ trixie main non-free-firmware contrib non-free" "$T/sources.list"
expect "deb-src http://deb.debian.org/debian/ trixie main non-free-firmware contrib non-free" "$T/sources.list"
expect "deb [arch=amd64 signed-by=/usr/share/keyrings/debian-archive-keyring.gpg] http://security.debian.org/debian-security trixie-security main contrib non-free non-free-firmware" "$T/sources.list"
expect "deb http://deb.debian.org/debian/ trixie-updates main contrib non-free non-free-firmware" "$T/sources.list"
expect "deb https://packages.example.com/repo stable main" "$T/sources.list"
expect "Components: main non-free-firmware contrib non-free" "$T/d/debian.sources"
expect "Components: main contrib non-free non-free-firmware" "$T/d/debian.sources"
[[ "$(grep -c '^Components:' "$T/d/debian.sources")" == 2 ]] || { echo "FAIL: deb822 blocks changed"; exit 1; }
# DVD-only install: no network source at all -> Debian's servers are added
printf 'deb cdrom:[Debian GNU/Linux 13 DVD]/ trixie main\n' > "$T/sources.list"; rm -f "$T/d/"*
fix_sources_files
expect "deb http://deb.debian.org/debian trixie main contrib non-free non-free-firmware" "$T/sources.list"
expect "deb http://security.debian.org/debian-security trixie-security main contrib non-free non-free-firmware" "$T/sources.list"
fix_sources_files
[[ "$(grep -c '^deb http://deb.debian.org/debian trixie main' "$T/sources.list")" == 1 ]] || { echo "FAIL: servers added twice"; cat "$T/sources.list"; exit 1; }
echo "sources OK"
