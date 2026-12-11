#!/usr/bin/env bash
# Fast checks that run on every push (and locally): scripts, configs, layout, QML, artwork.
#   tests/check.sh            all checks
# Needs: shellcheck, python3 (+ PyYAML), node. Optional: PySide6 (QML render), desktop-file-validate.
set -Eeuo pipefail
cd "$(dirname "$0")/.."
fail=0
pass() { printf '  \e[32m✓\e[0m %s\n' "$*"; }
bad()  { printf '  \e[31m✗ %s\e[0m\n' "$*"; fail=1; }

echo "Shell scripts"
mapfile -t scripts < <(grep -rlE '^#!.*\b(ba)?sh\b' --exclude-dir=.git --exclude-dir=build --exclude-dir=output . | grep -v '\.py$' | sort)
if shellcheck -x "${scripts[@]}"; then pass "shellcheck: ${#scripts[@]} scripts"; else bad "shellcheck"; fi
for s in "${scripts[@]}"; do bash -n "$s" || bad "syntax: $s"; done
mapfile -t pyscripts < <(grep -rlE '^#!.*python3' fendaros/files tests art 2>/dev/null | sort)
if python3 - "${pyscripts[@]}" <<'PY'; then pass "python syntax: ${#pyscripts[@]} scripts"; else bad "python syntax"; fi
import ast, sys
for f in sys.argv[1:]:
    ast.parse(open(f).read(), f)
PY

echo "Config files"
python3 - <<'PY' || fail=1
import glob, json, sys, yaml
ok = True
for f in glob.glob("fendaros/calamares/**/*.conf", recursive=True) + glob.glob("fendaros/calamares/**/*.desc", recursive=True):
    try: yaml.safe_load(open(f))
    except Exception as e: print(f"  ✗ YAML {f}: {e}"); ok = False
for f in glob.glob("fendaros/files/**/*.json", recursive=True):
    try: json.load(open(f))
    except Exception as e: print(f"  ✗ JSON {f}: {e}"); ok = False
import configparser
for f in glob.glob("fendaros/files/**/*.desktop", recursive=True) + glob.glob("fendaros/files/**/*.plymouth", recursive=True):
    c = configparser.ConfigParser(interpolation=None, strict=True)
    try: c.read(f)
    except Exception as e: print(f"  ✗ INI {f}: {e}"); ok = False
print("  ✓ YAML, JSON and INI files parse" if ok else "")
sys.exit(0 if ok else 1)
PY
if command -v desktop-file-validate >/dev/null; then
    for d in fendaros/files/usr/share/applications/*.desktop fendaros/files/etc/xdg/autostart/*.desktop; do
        out="$(desktop-file-validate "$d" 2>&1 | grep -v 'hint:' || true)"
        [[ -z "$out" ]] || bad "$d: $out"
    done
    pass "desktop files validated"
fi

echo "Package lists"
for l in fendaros/packages/*.list; do
    if grep -vE '^\s*(#|$)' "$l" | grep -vqE '^!?[a-z0-9][a-z0-9+.-]*(:i386)?$'; then bad "bad package name in $l"; fi
done
pass "package lists well-formed"

echo "Files every part of the system expects"
need=(
  fendaros/files/usr/share/fendaros/boot/theme.script
  fendaros/files/usr/share/fendaros/boot/boot.conf
  fendaros/files/usr/share/fendaros/boot/strings/en.ini
  fendaros/files/usr/share/fendaros/boot/qml/BootColumn.qml
  fendaros/files/usr/share/fendaros/boot/qml/PowerScreen.qml
  tests/fixtures/firmware-logo.bmp
  fendaros/files/usr/share/fendaros/mark.svg
  fendaros/files/usr/share/plasma/look-and-feel/org.fendaros.desktop/contents/splash/images/background.jpg
  fendaros/files/usr/share/fendaros/grub/theme.txt
  fendaros/files/usr/share/fendaros/grub/background.png
  fendaros/files/usr/share/fendaros/login-background.jpg
  fendaros/files/usr/share/wallpapers/FendarOS/metadata.json
  fendaros/files/usr/share/wallpapers/FendarOS/contents/images/1920x1080.jpg
  fendaros/files/usr/share/wallpapers/FendarOS/contents/images_dark/1920x1080.jpg
  fendaros/files/usr/share/plasma/look-and-feel/org.fendaros.desktop/contents/splash/Splash.qml
  fendaros/files/usr/share/icons/hicolor/scalable/apps/fendaros.svg
  fendaros/calamares/branding/fendaros/branding.desc
  fendaros/calamares/branding/fendaros/show.qml
  iso/config/fendaros-art/splash-uefi.png
  iso/config/fendaros-art/splash-bios.png
)
for f in "${need[@]}"; do [[ -s "$f" ]] || bad "missing $f"; done
# every picture the start-up screen script names must exist (text-*.png and
# firmware-logo.png are drawn on the PC by fendaros-boot-screens)
while IFS= read -r img; do
    case "$img" in text-*|firmware-logo.png) continue ;; esac
    [[ -s "fendaros/files/usr/share/fendaros/boot/images/$img" ]] || bad "start-up screen picture missing: $img"
done < <(grep -oE '(Image|fit)\("[^"]+"' fendaros/files/usr/share/fendaros/boot/theme.script | sed -E 's/(Image|fit)\("//; s/"$//' | sort -u)
# every word the screens use is in English (other languages fall back to it)
for k in starting welcome shutting_down shutting_down_detail restarting restarting_detail signing_out \
         signing_out_detail updating updating_detail details_hint slow blocked_shutdown blocked_restart \
         blocked_sign_out blocked_detail slow_detail an_app show_app keep_waiting force_shutdown \
         force_restart force_sign_out waiting_for; do
    grep -q "^$k *=" fendaros/files/usr/share/fendaros/boot/strings/en.ini || bad "no English words for \"$k\""
done
for k in nw n ne w c e sw s se; do [[ -s "fendaros/files/usr/share/fendaros/grub/select_$k.png" ]] || bad "GRUB highlight select_$k.png missing"; done
for fnt in $(grep -oE '"Inter [A-Za-z ]+ [0-9]+"' fendaros/files/usr/share/fendaros/grub/theme.txt | tr -d '"' | tr ' ' '_' | sort -u); do
    name="${fnt//_/ }"
    found=0
    for p in fendaros/files/usr/share/fendaros/grub/*.pf2; do
        if python3 -c "import struct,sys
d=open(sys.argv[1],'rb').read();i=0
while i<len(d):
    t=d[i:i+4];n=struct.unpack('>I',d[i+4:i+8])[0]
    if t==b'NAME': sys.exit(0 if d[i+8:i+8+n].rstrip(b'\0').decode()==sys.argv[2] else 1)
    i+=8+n
sys.exit(1)" "$p" "$name"; then found=1; fi
    done
    [[ $found -eq 1 ]] || bad "GRUB font '$name' used by theme.txt is not shipped"
done
pass "artwork and fonts present"

echo "Plasma layout"
if node tests/layout-test.js >/dev/null && node tests/layout-test.js --live >/dev/null; then pass "layout script (installed + live)"; else bad "layout script"; fi
if node tests/topbar-update-test.js >/dev/null; then pass "top bar update for earlier installs"; else bad "top bar update script"; fi

if python3 -c "import PySide6" 2>/dev/null; then
    echo "QML"
    # the auto-login welcome pictures exist only while auto-login is on
    if python3 tests/render_qml.py fendaros/files/usr/share/plasma/look-and-feel/org.fendaros.desktop/contents/splash/Splash.qml /tmp/fendaros-splash.png 1280 720 stage=3 --wait 1200 \
            --allow "Cannot open: file:///var/lib/fendaros/boot/" >/tmp/fendaros-qml.log 2>&1; then
        pass "login splash renders without warnings"
    else
        cat /tmp/fendaros-qml.log
        bad "Splash.qml"
    fi
    bc=fendaros/files/usr/share/fendaros/boot/qml/BootColumn.qml
    for k in boot welcome power; do
        if python3 tests/render_qml.py "$bc" "/tmp/fendaros-bootcolumn-$k.png" 1280 720 kind=$k "title=Shutting down FendarOS" \
                "detail=Saving your work and powering off safely" --wait 600 >/tmp/fendaros-qml.log 2>&1; then
            pass "start-up look ($k) renders without warnings"
        else
            cat /tmp/fendaros-qml.log
            bad "BootColumn.qml ($k)"
        fi
    done
fi

if [[ $fail -ne 0 ]]; then echo "Some checks failed."; exit 1; fi
echo "All checks passed."
