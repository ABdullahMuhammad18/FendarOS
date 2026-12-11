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

if (( fails )); then exit 1; fi
echo "Boot menu after an unfinished start: OK"
