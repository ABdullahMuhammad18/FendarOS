#!/usr/bin/env bash
# Unit test: package lists are read correctly; unknown optional packages are skipped,
# unknown critical (!) packages stop the setup.
set -Eeuo pipefail
cd "$(dirname "$0")/.."
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
mkdir -p "$T/bin" "$T/pk"
cat > "$T/bin/apt-cache" <<'S'
#!/bin/sh
# "show NAME": succeed for every name except those containing "missing"
case "$2" in *missing*) exit 100 ;; *) exit 0 ;; esac
S
cat > "$T/bin/apt-get" <<'S'
#!/bin/sh
echo "$@" >> "$APT_LOG"
S
chmod +x "$T/bin/"*
printf '# comment\n!core-a\noptional-b   # trailing comment\n\nmissing-c\nwine32:i386\n' > "$T/pk/good.list"
printf '!core-a\n!missing-critical\n' > "$T/pk/bad.list"
export PATH="$T/bin:$PATH" APT_LOG="$T/apt.log"
# shellcheck disable=SC1091
source fendaros/setup.sh
PKG_DIR="$T/pk"
WORK="$T"
install_list good >/dev/null
grep -q -- "install core-a optional-b wine32:i386$" "$APT_LOG" || { echo "FAIL: wrong install line: $(cat "$APT_LOG")"; exit 1; }
grep -qx "missing-c" "$T/skipped" || { echo "FAIL: missing-c not reported as skipped"; exit 1; }
if (install_list bad >/dev/null 2>&1); then echo "FAIL: missing critical package did not stop setup"; exit 1; fi
echo "packages OK"
