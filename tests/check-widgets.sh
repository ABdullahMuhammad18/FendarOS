#!/usr/bin/env bash
# Check that every Plasma widget the FendarOS layout uses is installed, so the top
# bar and dock never show a "this widget could not be loaded" placeholder.
#   tests/check-widgets.sh [ROOT]          ROOT: an installed system or unpacked image (default /)
#   tests/check-widgets.sh --list FILE     the same, against a file listing of an image
set -Eeuo pipefail
cd "$(dirname "$0")/.."
LAYOUT=fendaros/files/usr/share/plasma/look-and-feel/org.fendaros.desktop/contents/layouts/org.kde.plasma.desktop-layout.js
mapfile -t ids < <(grep -oE '"org\.(kde\.plasma|fendaros)\.[a-z.]+"' "$LAYOUT" | tr -d '"' | grep -v '^org.kde.plasma.desktop$\|^org.kde.plasma.image$' | sort -u)
mode=root; root="${1:-/}"; list=""
if [[ "${1:-}" == --list ]]; then mode=list; list="${2:?file listing needed}"; fi
missing=0
for id in "${ids[@]}"; do
    [[ "$id" == org.kde.plasma.folder ]] && continue
    found=0
    for p in "usr/share/plasma/plasmoids/$id/metadata.json" "usr/lib/x86_64-linux-gnu/qt6/plugins/plasma/applets/$id.so"; do
        if [[ $mode == root ]]; then [[ -e "$root/$p" ]] && found=1
        else grep -qF "/$p" "$list" && found=1; fi
    done
    if [[ $found -eq 1 ]]; then echo "  ✓ $id"; else echo "  ✗ $id is used by the layout but not installed"; missing=1; fi
done
exit "$missing"
