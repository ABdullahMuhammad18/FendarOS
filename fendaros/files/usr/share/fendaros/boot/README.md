# FendarOS start-up and shutdown screens

States (same names in the code and the tests):

| State | Where | What it shows |
|---|---|---|
| `firmware_handoff` | Plymouth, start-up | the PC maker's logo from the firmware, where the firmware drew it, on black (0.6 s) |
| `os_starting` | Plymouth, start-up | FendarOS mark and name, "Starting a focused, secure workspace", a thin moving line |
| `session_ready` | login screen (SDDM) / splash | the login screen fades in from the same picture; with auto-login, "Welcome to FendarOS" |
| `signing_out` / `shutting_down` / `restarting` | in the session (fendaros-power-screen), then Plymouth | power symbol, title, detail, thin line |
| `recovery` | Plymouth | a system message (for example a disk check) or "taking longer than usual", and "Press Esc to see details"; after a start that did not finish, the boot menu shows for 10 s next time (recovery mode) |

Files:

- `theme.script`: the Plymouth script; `fendaros-boot-screens generate` adds a header
  and writes the theme to `/usr/share/plymouth/themes/fendaros` with the words drawn
  in the system language (`strings/<lang>.ini`) for this PC's screen.
- `images/`: pictures (drawn by `art/generate.py boot`).
- `qml/BootColumn.qml`: the same look in QtQuick (login screen hand-off, auto-login
  welcome); `qml/PowerScreen.qml`: the in-session power screen.
- `boot.conf`: settings (copy keys to `/etc/fendaros/boot.conf` to change them).

Firmware logo: read from this PC's firmware (ACPI BGRT table, the picture the
firmware shows while starting) by `fendaros-boot-screens` on the PC itself, and kept
only in the generated theme as `firmware-logo.png`. FendarOS ships no PC maker's
logo and never draws, recolours or animates one; it is shown as the firmware gives
it, only before FendarOS's own screen. Without a firmware logo (for example in a
virtual machine), the start-up goes straight to FendarOS's screen.

Look at a screen without restarting (needs `sudo apt install plymouth-x11`):

    sudo fendaros-boot-screens preview boot|handoff|shutdown|reboot|updates|recovery|password [--reduced-motion]
    fendaros-power-screen --preview        # keys 1-6: each in-session state; Q closes

Tests: `tests/plymouth-preview.sh` (every state at six screen shapes, motion and
reduced motion, nothing cut off), `tests/power-screen-test.sh` (sign-out, shutdown,
restart, an app that blocks, a timeout, cancel), `tests/grub-recovery-test.sh`.
