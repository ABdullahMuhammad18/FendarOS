#!/usr/bin/env bash
# Boot the FendarOS ISO in a virtual machine and check it reaches the desktop.
#
#   tests/boot-test.sh output/FendarOS-1.0-amd64.iso [outdir]
#
# 1. Live boot with the ISO's own kernel and a serial log, once plain and once with
#    the boot animation ("quiet splash"): both must reach the graphical login (SDDM);
#    screenshots every minute and of the live desktop are saved.
# 2. UEFI boot through the ISO's GRUB menu (OVMF firmware): screenshots of the boot
#    menu and of what follows are saved for a visual check.
# Needs: qemu-system-x86, ovmf, xorriso, python3. Uses KVM when /dev/kvm is usable.
set -Eeuo pipefail

ISO="$(readlink -f "${1:?usage: boot-test.sh ISO [outdir]}")"
OUT="$(mkdir -p "${2:-boot-test}" && cd "${2:-boot-test}" && pwd)"
TIMEOUT=900
T="$(mktemp -d)"
QPID=""
cleanup() { [[ -n "$QPID" ]] && kill "$QPID" 2>/dev/null; rm -rf "$T"; return 0; }
trap cleanup EXIT

ACCEL=(-machine q35)
if [[ -w /dev/kvm ]]; then ACCEL=(-machine "q35,accel=kvm" -cpu host); TIMEOUT=600; else echo "No KVM: this will be slow"; fi

monitor() { # monitor SOCKET "command"
    python3 - "$1" "$2" <<'PY'
import socket, sys, time
s = socket.socket(socket.AF_UNIX); s.connect(sys.argv[1]); time.sleep(0.3); s.recv(65536)
s.send((sys.argv[2] + "\n").encode()); time.sleep(2); s.close()
PY
}
shot() { # shot SOCKET NAME
    monitor "$1" "screendump $T/$2.ppm" || return 0
    if command -v convert >/dev/null; then convert "$T/$2.ppm" "$OUT/$2.png"; else cp "$T/$2.ppm" "$OUT/$2.ppm"; fi
    echo "  screenshot: $2"
}

kernel="$(xorriso -indev "$ISO" -find /live -type f -name 'vmlinuz*' 2>/dev/null | head -1 | tr -d "'")"
initrd="$(xorriso -indev "$ISO" -find /live -type f -name 'initrd.img*' 2>/dev/null | head -1 | tr -d "'")"
[[ -n "$kernel" && -n "$initrd" ]] || { echo "FAIL: no kernel/initrd in /live of the ISO"; exit 1; }
xorriso -osirrox on -indev "$ISO" -extract "$kernel" "$T/vmlinuz" -extract "$initrd" "$T/initrd" >/dev/null 2>&1

# live_boot NAME "EXTRA KERNEL ARGS" -> boots the live system with a serial log;
# returns 0 when the graphical login is reached, and leaves screenshots + log in $OUT.
live_boot() {
    local name="$1" extra="$2" start reached=0
    echo "==> $name: live boot ($kernel) with: $extra"
    qemu-system-x86_64 "${ACCEL[@]}" -m 6144 -smp 4 -cdrom "$ISO" \
        -kernel "$T/vmlinuz" -initrd "$T/initrd" \
        -append "boot=live components hostname=fendaros username=user $extra console=tty0 console=ttyS0,115200 systemd.show_status=1" \
        -vga virtio -display none -serial "file:$OUT/$name-serial.log" \
        -monitor "unix:$T/$name.sock,server,nowait" -daemonize -pidfile "$T/$name.pid"
    QPID="$(cat "$T/$name.pid")"
    start=$SECONDS
    while (( SECONDS - start < TIMEOUT )); do
        # systemd stops printing status once the console gets a login prompt, so the
        # login screen (SDDM) starting is the sign that the graphical boot finished.
        if sed 's/\x1b\[[0-9;]*m//g' "$OUT/$name-serial.log" 2>/dev/null \
            | grep -qE "Reached target .*[Gg]raphical|Started sddm\.service|Started .*Simple Desktop Display Manager"; then
            reached=1; break
        fi
        kill -0 "$QPID" 2>/dev/null || break
        (( (SECONDS - start) % 60 < 5 )) && shot "$T/$name.sock" "$name-at-$((SECONDS - start))s"
        sleep 5
    done
    if [[ $reached -ne 1 ]]; then
        echo "  the login screen did not start within ${TIMEOUT}s"
        shot "$T/$name.sock" "$name-failed"
        monitor "$T/$name.sock" "info status" || true
        echo "  ---- last 200 lines of the serial log ----"
        sed 's/\x1b\[[0-9;]*m//g' "$OUT/$name-serial.log" | grep -v '^\s*$' | tail -200
        kill "$QPID" 2>/dev/null || true; QPID=""
        return 1
    fi
    echo "  login screen (SDDM) started after $((SECONDS - start))s"
    sleep 120
    shot "$T/$name.sock" "$name-desktop"
    if grep -qE "\[FAILED\]" <(sed 's/\x1b\[[0-9;]*m//g' "$OUT/$name-serial.log"); then
        echo "  note: some services reported FAILED:"
        sed 's/\x1b\[[0-9;]*m//g' "$OUT/$name-serial.log" | grep -E "\[FAILED\]" | sed 's/^/    /' | head -20
    fi
    kill "$QPID" 2>/dev/null || true; QPID=""
    sleep 2
    return 0
}

result=0
live_boot plain "" || result=1
live_boot splash "quiet splash" || result=1
[[ -f "$OUT/plain-desktop.png" ]] && cp "$OUT/plain-desktop.png" "$OUT/live-desktop.png"
[[ -f "$OUT/splash-desktop.png" ]] && cp "$OUT/splash-desktop.png" "$OUT/live-desktop.png"

echo "==> Test 2: UEFI boot through the ISO's own boot menu"
ovmf=""
for f in /usr/share/ovmf/OVMF.fd /usr/share/OVMF/OVMF_CODE.fd /usr/share/qemu/OVMF.fd; do [[ -f "$f" ]] && { ovmf="$f"; break; }; done
if [[ -z "$ovmf" ]]; then echo "  skipped (no OVMF firmware)"; exit "$result"; fi
qemu-system-x86_64 "${ACCEL[@]}" -m 6144 -smp 4 -bios "$ovmf" -cdrom "$ISO" \
    -vga virtio -display none -monitor "unix:$T/m2.sock,server,nowait" -daemonize -pidfile "$T/q2.pid"
QPID="$(cat "$T/q2.pid")"
sleep 12; shot "$T/m2.sock" uefi-boot-menu
sleep 40; shot "$T/m2.sock" uefi-boot-splash
sleep 80; shot "$T/m2.sock" uefi-after-boot
kill "$QPID" 2>/dev/null || true; QPID=""
if [[ $result -ne 0 ]]; then echo "FAIL"; exit 1; fi
echo "PASS"
