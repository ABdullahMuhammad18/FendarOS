#!/usr/bin/env bash
# The boot menu after a start that did not finish (power cut, crash):
#   - /etc/grub.d/05_fendaros_recovery writes valid GRUB script on a plain
#     ext4 disk, and nothing on LVM/encrypted disks or btrfs
#   - "fendaros-boot-screens boot-ok" clears the note once FendarOS started
# Needs grub-common (grub-script-check, grub-editenv).
set -Eeuo pipefail
cd "$(dirname "$0")/.."
T="$(mktemp -d)"
trap 'rm -rf "$T"' EXIT
SNIP=fendaros/files/etc/grub.d/05_fendaros_recovery
fails=0
fail() { echo "FAIL: $*"; fails=$((fails + 1)); }

mkdir -p "$T/bin"
# shellcheck disable=SC2016  # $1 is for the fake grub-probe, not this script
fake() { printf '#!/bin/sh\ncase "$1" in --target=fs) echo %s ;; --target=abstraction) echo %s ;; esac\n' "$1" "$2" > "$T/bin/grub-probe"; chmod +x "$T/bin/grub-probe"; }

# plain ext4: a fragment, valid inside a Debian-like grub.cfg
fake ext2 ""
PATH="$T/bin:$PATH" sh "$SNIP" > "$T/frag"
grep -q 'save_env fendaros_boot' "$T/frag" || fail "no note written on ext4"
# shellcheck disable=SC2016  # GRUB script, not shell
{
    echo 'if [ -s $prefix/grubenv ]; then set have_grubenv=true; load_env; fi'
    echo 'set timeout_style=hidden'
    echo 'set timeout=0'
    cat "$T/frag"
    echo "menuentry 'FendarOS' { true }"
} > "$T/grub.cfg"
grub-script-check "$T/grub.cfg" || fail "grub-script-check rejects the boot menu fragment"
# LVM / encrypted / btrfs: nothing
fake ext2 lvm
[[ -z "$(PATH="$T/bin:$PATH" sh "$SNIP")" ]] || fail "wrote a note on LVM"
fake btrfs ""
[[ -z "$(PATH="$T/bin:$PATH" sh "$SNIP")" ]] || fail "wrote a note on btrfs"

# boot-ok clears the note
grub-editenv "$T/grubenv" create
grub-editenv "$T/grubenv" set fendaros_boot=started
FENDAROS_GRUBENV="$T/grubenv" FENDAROS_BOOT_STATE="$T/state" FENDAROS_BOOT_SHARE="$PWD/fendaros/files/usr/share/fendaros/boot" \
    python3 fendaros/files/usr/local/sbin/fendaros-boot-screens boot-ok || fail "boot-ok failed"
grub-editenv "$T/grubenv" list | grep -q fendaros_boot && fail "boot-ok did not clear the note"

# "Undo the last update" boot entry: valid GRUB script, boots into the undo screen
UNDO=fendaros/files/etc/grub.d/42_fendaros_undo
mkdir -p "$T/boot"
: > "$T/boot/vmlinuz-6.12.0-9-amd64"; : > "$T/boot/initrd.img-6.12.0-9-amd64"
printf '#!/bin/sh\nexit 0\n' > "$T/bin/timeshift"; chmod +x "$T/bin/timeshift"
cat > "$T/bin/grub-probe" <<'PROBE'
#!/bin/sh
for a in "$@"; do case "$a" in
    --target=device) echo /dev/nvme0n1p2; exit 0 ;;
    --target=fs) echo ext2; exit 0 ;;
    --target=fs_uuid) echo 0f1e2d3c-4b5a-6978-8796-a5b4c3d2e1f0; exit 0 ;;
    --target=partmap) echo gpt; exit 0 ;;
    --target=abstraction) exit 0 ;;
    --target=compatibility_hint) echo hd0,gpt2; exit 0 ;;
    --target=drive) echo "(hd0,gpt2)"; exit 0 ;;
    --target=bios_hints|--target=efi_hints|--target=baremetal_hints|--target=arc_hints) echo "--hint=hd0,gpt2"; exit 0 ;;
    --target=cryptodisk_uuid|--target=msdos_parttype|--target=gpt_parttype) exit 0 ;;
esac; done
exit 0
PROBE
chmod +x "$T/bin/grub-probe"
# shellcheck disable=SC2016  # the $1 is for the little script being written
printf '#!/bin/sh\necho "$1" | sed "s|^%s||"\n' "$T" > "$T/bin/grub-mkrelpath"; chmod +x "$T/bin/grub-mkrelpath"
sed "s|/boot/|$T/boot/|g" "$UNDO" > "$T/42_undo"
if PATH="$T/bin:$PATH" sh "$T/42_undo" > "$T/undo.cfg" 2> "$T/undo.err"; then
    grep -q "systemd.unit=fendaros-undo.target" "$T/undo.cfg" || fail "undo entry does not start the undo screen"
    grep -q -- "--id fendaros-undo" "$T/undo.cfg" || fail "undo entry has no id (grub-reboot needs it)"
    grub-script-check "$T/undo.cfg" || fail "grub-script-check rejects the undo entry"
else
    fail "the undo entry script failed: $(cat "$T/undo.err")"
fi

# the apt hook counts updates and removals, not new installs
python3 - <<'PY' || fail "apt hook counting"
import importlib.machinery, importlib.util
l = importlib.machinery.SourceFileLoader("rp", "fendaros/files/usr/local/sbin/fendaros-restore-point")
s = importlib.util.spec_from_loader("rp", l); m = importlib.util.module_from_spec(s); l.exec_module(m)
data = "VERSION 2\nAPT::Architecture=amd64\n\nfendaros 1.0.32 < 1.0.33 /x.deb\nnew - < 2.0 /y.deb\nold 1.0 > - **REMOVE**\n"
assert m.planned_changes(data) == 2, m.planned_changes(data)
assert m.planned_changes("VERSION 2\na=b\n\nnew - < 2.0 /y.deb\n") == 0
PY

# making a restore point: Timeshift is called the way Debian 13's Timeshift
# (24.06) accepts. It refuses "--tags O", which 1.0.34 passed, so no restore
# point was ever made.
python3 - <<'PY' || fail "restore point: Timeshift command"
import importlib.machinery, importlib.util, subprocess, tempfile, types
l = importlib.machinery.SourceFileLoader("rp", "fendaros/files/usr/local/sbin/fendaros-restore-point")
s = importlib.util.spec_from_loader("rp", l); m = importlib.util.module_from_spec(s); l.exec_module(m)
calls = []
def fake_run(cmd, **kw):
    calls.append(list(cmd))
    if "timeshift" in cmd and "--create" in cmd:
        tags = cmd[cmd.index("--tags") + 1] if "--tags" in cmd else ""
        ok = all(t.strip().upper() in ("B", "H", "D", "W", "M") for t in tags.split(",")) if tags else True
        return types.SimpleNamespace(returncode=0 if ok else 1, stdout="", stderr="" if ok else "E: Expected values: O, B, H, D, W, M")
    return types.SimpleNamespace(returncode=0, stdout="", stderr="")
m.subprocess.run = fake_run
m.running_system = lambda: True
m.configured = lambda: True
m.points = lambda: []
m.room_for_first = lambda: (True, 0)
m.refresh = lambda paused=None: None
m.LOCK = tempfile.mktemp()
assert m.make("test"), "make() reported a failure"
create = [c for c in calls if "--create" in c][0]
assert "--comments" in create and create[create.index("--comments") + 1].startswith("FendarOS:"), create
PY

if (( fails )); then exit 1; fi
echo "Boot menu after an unfinished start, Undo the last update, apt hook, Timeshift command: OK"
