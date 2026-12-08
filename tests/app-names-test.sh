#!/usr/bin/env bash
# Unit test: launchers get simple names, keep the old name searchable, keep their
# actions, and disappear again when the app is removed.
set -Eeuo pipefail
cd "$(dirname "$0")/.."
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
mkdir -p "$T/src"
cat > "$T/src/org.kde.dolphin.desktop" <<'D'
[Desktop Entry]
Type=Application
Name=Dolphin
Name[de]=Dolphin
GenericName=File Manager
Exec=dolphin %u
Keywords=files;folders
Actions=new-window;

[Desktop Action new-window]
Name=Open a New Window
Exec=dolphin
D
printf '[Desktop Entry]\nType=Application\nName=Konsole\nExec=konsole\n' > "$T/src/org.kde.konsole.desktop"
printf '[Desktop Entry]\nType=Application\nName=Mine\nExec=x\n' > "$T/src/mine.desktop"
export FENDAROS_APPS_SRC="$T/src" FENDAROS_APPS_DST="$T/dst"
run() { bash fendaros/files/usr/local/sbin/fendaros-app-names; }
run
f="$T/dst/org.kde.dolphin.desktop"
fail() { echo "FAIL: $*"; cat "$f" 2>/dev/null; exit 1; }
grep -qx 'Name=Files' "$f" || fail "Dolphin not renamed"
grep -q '^Name\[de\]' "$f" && fail "translated names kept"
grep -qx 'Keywords=files;folders;Dolphin;' "$f" || fail "old name not searchable"
grep -qx 'Name=Open a New Window' "$f" || fail "action name changed"
grep -qx 'Name=Terminal' "$T/dst/org.kde.konsole.desktop" || fail "Konsole not renamed"
[[ ! -e "$T/dst/mine.desktop" ]] || fail "an app not on the list was touched"
if command -v desktop-file-validate >/dev/null; then desktop-file-validate "$T"/dst/*.desktop; fi
run; run                                  # running again changes nothing
[[ "$(grep -c '^Keywords=' "$f")" == 1 ]] || fail "keywords duplicated on re-run"
rm "$T/src/org.kde.konsole.desktop"; run
[[ ! -e "$T/dst/org.kde.konsole.desktop" ]] || fail "launcher of a removed app kept"
printf '[Desktop Entry]\nName=Hand made\n' > "$T/dst/org.kde.dolphin.desktop"; run
grep -qx 'Name=Hand made' "$T/dst/org.kde.dolphin.desktop" || fail "overwrote an admin's own launcher"
echo "app names OK"
