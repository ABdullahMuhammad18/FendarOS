#!/usr/bin/env python3
"""Boot the FendarOS ISO in a virtual machine and screenshot every part of the UI.

    tests/ui-tour.py FendarOS.iso screenshots/

Drives the live session through the VM's serial console (logged in as the live
user) and the QEMU monitor (keyboard shortcuts, screenshots). Needs KVM,
qemu-system-x86, xorriso, qemu-img and Pillow.
"""
import os
import re
import socket
import subprocess
import sys
import tempfile
import threading
import time

from PIL import Image

ISO = os.path.abspath(sys.argv[1])
OUT = os.path.abspath(sys.argv[2] if len(sys.argv) > 2 else "screenshots")
os.makedirs(OUT, exist_ok=True)
T = tempfile.mkdtemp()
SERIAL, MON = os.path.join(T, "serial.sock"), os.path.join(T, "mon.sock")
log = open(os.path.join(OUT, "tour-serial.log"), "w", errors="replace")
buf = []
lock = threading.Lock()
shots = []


def say(msg):
    print(msg, flush=True)


def iso_path(pattern):
    out = subprocess.run(["xorriso", "-indev", ISO, "-find", "/live", "-type", "f", "-name", pattern],
                         capture_output=True, text=True).stdout
    paths = [p.strip("'") for p in out.split() if p.startswith("'/live")]
    if not paths:
        sys.exit(f"no {pattern} in the ISO")
    return paths[0]


kernel, initrd = iso_path("vmlinuz*"), iso_path("initrd.img*")
subprocess.run(["xorriso", "-osirrox", "on", "-indev", ISO, "-extract", kernel, f"{T}/vmlinuz",
                "-extract", initrd, f"{T}/initrd"], check=True, capture_output=True)
subprocess.run(["qemu-img", "create", "-f", "qcow2", f"{T}/disk.qcow2", "64G"], check=True, capture_output=True)

accel = ["-machine", "q35,accel=kvm", "-cpu", "host"] if os.access("/dev/kvm", os.W_OK) else ["-machine", "q35"]
qemu = subprocess.Popen(
    ["qemu-system-x86_64", *accel, "-m", "6144", "-smp", "4",
     "-cdrom", ISO, "-drive", f"file={T}/disk.qcow2,if=virtio",
     "-kernel", f"{T}/vmlinuz", "-initrd", f"{T}/initrd",
     "-append", "boot=live components quiet splash hostname=fendaros username=user "
                "console=tty0 console=ttyS0,115200",
     "-vga", "none", "-device", "virtio-vga,xres=1920,yres=1080",
     "-display", "none", "-serial", f"unix:{SERIAL},server,nowait",
     "-monitor", f"unix:{MON},server,nowait", "-nic", "user,model=virtio-net-pci"])


def connect(path):
    for _ in range(100):
        try:
            s = socket.socket(socket.AF_UNIX)
            s.connect(path)
            return s
        except OSError:
            time.sleep(0.1)
    sys.exit(f"cannot connect to {path}")


ser = connect(SERIAL)


def reader():
    while True:
        try:
            data = ser.recv(4096)
        except OSError:
            return
        if not data:
            return
        text = data.decode("utf-8", "replace")
        log.write(text)
        log.flush()
        with lock:
            buf.append(text)


threading.Thread(target=reader, daemon=True).start()


def output():
    with lock:
        return "".join(buf)


def wait_for(pattern, timeout, start=0):
    end = time.time() + timeout
    rx = re.compile(pattern)
    while time.time() < end:
        m = rx.search(re.sub(r"\x1b\[[0-9;?]*[a-zA-Z]", "", output()[start:]))
        if m:
            return m
        time.sleep(0.5)
    return None


def send(text):
    ser.sendall(text.encode())


def monitor(cmd):
    s = connect(MON)
    s.settimeout(3)
    try:
        s.recv(4096)
    except OSError:
        pass
    s.sendall((cmd + "\n").encode())
    time.sleep(0.6)
    try:
        s.recv(65536)
    except OSError:
        pass
    s.close()


def shot(name, title):
    ppm = os.path.join(T, name + ".ppm")
    if os.path.exists(ppm):
        os.unlink(ppm)
    monitor(f"screendump {ppm}")
    for _ in range(20):
        if os.path.exists(ppm) and os.path.getsize(ppm) > 1000:
            break
        time.sleep(0.25)
    time.sleep(0.5)
    try:
        Image.open(ppm).convert("RGB").save(os.path.join(OUT, name + ".png"), optimize=True)
        shots.append((name, title))
        say(f"  screenshot {name}: {title}")
    except Exception as e:  # keep going: one missing picture is not worth stopping the tour
        say(f"  screenshot {name} failed: {e}")


def key(combo, hold=None):
    monitor(f"sendkey {combo}" + (f" {hold}" if hold else ""))
    time.sleep(0.3)


counter = [0]


def sh(cmd, timeout=60, wait=0.0, sep="; "):
    """Run a shell command in the serial login shell and wait until it returns."""
    counter[0] += 1
    marker = f"@@DONE{counter[0]}@@"
    start = len(output())
    send(f"{cmd}{sep}echo {marker[:2]}''{marker[2:]}\n")
    if not wait_for(re.escape(marker), timeout, start):
        say(f"  (timeout: {cmd[:60]})")
    if wait:
        time.sleep(wait)


def bg(cmd, wait):
    """Start a program in the background (the "&" already ends the command)."""
    sh(f"( {cmd} ) >/dev/null 2>&1 &", 10, wait, sep=" ")


# ---------------------------------------------------------------- boot
say("==> Booting the live ISO")
t0 = time.time()
n = 0
while time.time() - t0 < 50:
    time.sleep(2.5)
    n += 1
    shot(f"00-boot-{n:02d}", f"Boot, {time.time() - t0:.0f} s after power-on")
    if wait_for(r"login:", 0):
        break
if not wait_for(r"login:", 300):
    say("FAIL: no login prompt on the serial console")
    shot("99-failed", "Failure")
    qemu.kill()
    sys.exit(1)
say(f"  booted in {time.time() - t0:.0f} s; letting the desktop settle")
time.sleep(45)

# ---------------------------------------------------------------- serial login
send("\n")
wait_for(r"login:", 20)
send("user\n")
if wait_for(r"[Pp]assword:", 20):
    send("live\n")
wait_for(r"\$ $|\$ ", 30)
sh("stty cols 220; export PS1='SH$ '")
sh("export XDG_RUNTIME_DIR=/run/user/$(id -u) DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/$(id -u)/bus "
   "QT_QPA_PLATFORM=wayland DISPLAY=:0; "
   "export WAYLAND_DISPLAY=$(basename $(ls -d $XDG_RUNTIME_DIR/wayland-* | grep -v lock | head -1)); "
   "echo wayland=$WAYLAND_DISPLAY")
sh("id; uname -r; plasmashell --version; kwin_wayland --version")

closeall = "pkill -f 'dolphin|konsole|systemsettings|kinfocenter|firefox|plasma-discover|virt-manager|kdialog|fendaros-welcome' ; true"


def finish():
    qemu.kill()
    with open(os.path.join(OUT, "index.md"), "w") as f:
        f.write("# FendarOS screenshots\n\n")
        for name, title in shots:
            f.write(f"- `{name}.png`: {title}\n")
    say(f"==> {len(shots)} screenshots in {OUT}")


if os.environ.get("TOUR_ONLY") == "diag":
    # Facts about the live system that the UI work needs (printed into tour-serial.log).
    say("==> Diagnostics")
    sh("echo LANG=$LANG LANGUAGE=$LANGUAGE; locale | head -3")
    sh("ls /usr/share/plasma/shells/org.kde.plasma.desktop/contents/lockscreen/; "
       "dpkg -S /usr/share/plasma/shells/org.kde.plasma.desktop/contents/lockscreen/LockScreenUi.qml")
    sh("ls /usr/share/sddm/themes/; ls /usr/bin/sddm*; cat /etc/sddm.conf.d/*.conf 2>/dev/null | head -20")
    sh("ls /etc/pam.d/ | tr '\\n' ' '; echo; cat /etc/pam.d/kde-fingerprint /etc/pam.d/kde-smartcard 2>&1 | grep -v '^#'")
    sh("dpkg -l | awk '/^ii/{print $2}' | grep -E 'fprint|accountsservice|pyqt6|pyside|qml6-module-(qtquick-effects|qt-labs|org-kde-kirigami)|kirigami|qml-module' | tr '\\n' ' '")
    sh("ls /usr/lib/x86_64-linux-gnu/qt6/plugins/plasma/kcms/systemsettings/ | tr '\\n' ' '")
    sh("ls /usr/lib/x86_64-linux-gnu/qt6/qml/QtQuick/ | tr '\\n' ' '; echo; ls /usr/lib/x86_64-linux-gnu/qt6/qml/Qt/labs/ | tr '\\n' ' '")
    sh("cat /etc/apt/sources.list; head -50 /etc/apt/sources.list.d/* 2>/dev/null")
    sh("flatpak remotes 2>&1")
    bg("plasma-discover > /tmp/discover.log 2>&1", 45)
    shot("diag-discover", "Discover")
    sh("grep -v -i 'qml\\|kirigami\\|qt.svg\\|binding loop' /tmp/discover.log | tail -60", 20)
    sh("pkill -f plasma-discover; sudo pkcon refresh 2>&1 | tail -15", 240)
    sh("fwupdmgr get-devices --no-unreported-check 2>&1 | tail -8; sudo fwupdmgr refresh 2>&1 | tail -6", 180)
    sh("qdbus6 org.kde.KWin /org/kde/KWin/InputDevice org.freedesktop.DBus.Introspectable.Introspect | head -60")
    sh("dev=$(qdbus6 org.kde.KWin /org/kde/KWin/InputDevice org.kde.KWin.InputDeviceManager.devicesSysNames | head -1); "
       "echo dev=$dev; qdbus6 org.kde.KWin /org/kde/KWin/InputDevice/$dev org.freedesktop.DBus.Introspectable.Introspect | grep -o 'property name=\"[a-zA-Z]*\" type=\"[a-z]*\" access=\"[a-z]*\"' | tr '\\n' ' '")
    sh("qdbus6 org.kde.kglobalaccel /component/kwin org.kde.kglobalaccel.Component.shortcutNames | tr '\\n' ' ' | head -c 6000")
    sh("qdbus6 org.kde.kglobalaccel /kglobalaccel org.kde.KGlobalAccel.allComponents | tr '\\n' ' '")
    sh("grep -n -A2 -i 'spectacle\\|krunner\\|systemmonitor\\|dolphin\\|konsole' ~/.config/kglobalshortcutsrc | head -60")
    sh("ls /usr/share/kglobalaccel/ | tr '\\n' ' '")
    sh("grep -rl 'X-KDE-Shortcuts' /usr/share/applications | head; grep -h 'X-KDE-Shortcuts' /usr/share/applications/*.desktop")
    sh("cat ~/.config/kcminputrc ~/.config/touchpadxlibinputrc 2>/dev/null | head -30")
    sh("id; ls -la /var/lib/AccountsService/icons/ 2>&1; ls -la ~/.face* 2>&1")
    finish()
    sys.exit(0)

# ---------------------------------------------------------------- desktop
say("==> Desktop")
shot("01-desktop-dark", "The desktop (dark): glass top bar and floating dock")
sh("echo '---- dock launcher config ----'; grep -n -A14 'plugin=org.kde.plasma.kickerdash' ~/.config/plasma-org.kde.plasma.desktop-appletsrc; "
   "echo '---- top menu config ----'; grep -n -A10 'plugin=org.kde.plasma.kickoff' ~/.config/plasma-org.kde.plasma.desktop-appletsrc")

key("alt-f1")
time.sleep(5)
shot("02-start-menu", "Start menu: search, pinned apps, recent files, your picture, power (Win key or Alt+F1)")
for k in ["t", "e", "r", "m"]:
    key(k)
time.sleep(2.5)
shot("02b-start-search", "Start menu: type to search apps, files and settings")
key("esc")
key("esc")
time.sleep(1)
key("meta_l-a")
time.sleep(3)
shot("03-app-grid", "All apps, full screen (dock button, Win+A, or pinch with four fingers)")
key("esc")
time.sleep(1.5)

# ---------------------------------------------------------------- apps
say("==> Apps")
bg("dolphin --new-window ~", 6)
shot("04-files", "Files (Dolphin): glass sidebar, traffic-light buttons")
sh(closeall, 15, 1.5)
bg("konsole --separate -e btop", 6)
shot("05-terminal", "Terminal (Konsole) with the glass FendarOS profile, running btop")
sh(closeall, 15, 1.5)
bg("systemsettings", 8)
shot("06-settings", "System Settings")
sh(closeall, 15, 1.5)
bg("systemsettings kcm_lookandfeel", 8)
shot("06b-appearance", "Settings: global theme (FendarOS)")
sh(closeall, 15, 1.5)
bg("kinfocenter kcm_about-distro", 7)
shot("07-about", "About this system")
sh(closeall, 15, 1.5)
bg("firefox-esr about:home", 16)
shot("08-browser", "Firefox")
sh(closeall, 15, 2)
sh("printf '%s\\n' 'polkit.addRule(function(a, s) { if (s.user == \"user\" && (a.id.indexOf(\"org.freedesktop.packagekit.\") == 0 || a.id.indexOf(\"org.freedesktop.Flatpak.\") == 0 || a.id.indexOf(\"org.freedesktop.fwupd\") == 0)) return polkit.Result.YES; });' "
   "| sudo tee /etc/polkit-1/rules.d/49-ui-tour.rules >/dev/null")
bg("plasma-discover", 30)
shot("09-app-store", "Discover: apps, Flatpaks and updates")
sh(closeall, 15, 1.5)
bg("virt-manager", 8)
shot("10-virtual-machines", "Virtual Machine Manager (Windows 11 or any OS, isolated)")
sh(closeall, 15, 1.5)

# ---------------------------------------------------------------- FendarOS tools
say("==> FendarOS Welcome")
bg("fendaros-welcome", 7)
shot("11-welcome", "Welcome: set up your picture, look, face unlock and Windows apps")
sh(closeall, 15, 1.5)
bg("fendaros-welcome --page picture", 7)
shot("12-welcome-picture", "Welcome: your picture (photo or a built-in one)")
sh(closeall, 15, 1.5)
bg("fendaros-welcome --page keys", 7)
shot("12b-welcome-shortcuts", "Welcome: Windows-style shortcuts and MacBook-style touchpad gestures")
sh(closeall, 15, 1.5)
bg("systemsettings kcm_users", 8)
shot("12c-settings-users", "Settings: your account and picture")
sh(closeall, 15, 1.5)

say("==> Windows-style shortcuts")
key("meta_l-e")
time.sleep(6)
shot("12d-win-e", "Win+E opens Files")
sh(closeall, 15, 1.5)
key("meta_l-i")
time.sleep(7)
shot("12e-win-i", "Win+I opens Settings")
sh(closeall, 15, 1.5)

# ---------------------------------------------------------------- top bar (macOS Tahoe style)
say("==> Control Center, battery, volume pop-up")
# Test-only shortcuts to open the two top bar menus, and a made-up battery
# (the virtual machine has none).
tahoe_js = ('var ps = panels(); for (var i = 0; i < ps.length; ++i) { var ws = ps[i].widgets(); '
            'for (var j = 0; j < ws.length; ++j) { var w = ws[j]; '
            'if (w.type == "org.fendaros.controlcenter") w.globalShortcut = "Meta+F11"; '
            'if (w.type == "org.fendaros.battery") { w.currentConfigGroup = ["General"]; '
            'w.writeConfig("demo", true); w.globalShortcut = "Meta+F12"; } } }')
sh(f"qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript '{tahoe_js}'", 20, 3)
shot("12f-top-bar", "Top bar: battery, Search, Control Center and the date, as on a Mac")
key("meta_l-f11")
time.sleep(2.5)
shot("12g-control-center", "Control Center: Wi-Fi, Bluetooth, Focus, Dark Mode, screenshot, brightness and sound")
key("esc")
time.sleep(1)
key("meta_l-f12")
time.sleep(2.5)
shot("12h-battery", "Battery menu: power source, time left, Energy Mode")
key("esc")
time.sleep(1)
sh("qdbus6 org.kde.plasmashell /org/kde/osdService org.kde.osdService.volumeChanged 55 100", 10, 0.4)
shot("12i-volume", "Volume pop-up, just above the dock")
time.sleep(2.5)

# ---------------------------------------------------------------- Windows apps
say("==> A Windows program")
# First run sets up the Windows folder (C:); skip the .NET and web-engine installers here.
# Windows programs draw through Xwayland, which needs the session's X key.
sh("export XAUTHORITY=$(ls $XDG_RUNTIME_DIR/xauth_* 2>/dev/null | head -1); echo xauth=$XAUTHORITY", 10)
sh("WINEDLLOVERRIDES='mscoree,mshtml=' WINEDEBUG=-all wineboot -i", 300, 2)
bg("WINEDEBUG=-all wine notepad", 10)
shot("12j-windows-app", "A Windows program (Notepad) running with Wine")
sh("wineserver -k; true", 30, 1)

# ---------------------------------------------------------------- window management
say("==> Window management")
bg("dolphin --new-window ~", 4)
bg("konsole --separate", 3)
bg("kwrite", 4)
key("meta_l-tab")
time.sleep(3)
shot("13-overview", "All windows (Win+Tab, or three fingers up)")
key("esc")
time.sleep(1.5)
monitor("sendkey alt-tab 4000")
time.sleep(1.2)
shot("14-window-switcher", "Window switcher (Alt+Tab)")
time.sleep(3)
bg("kdialog --title FendarOS --passivepopup 'Notifications look like this.' 8", 2)
shot("15-notification", "A notification")
sh(closeall + "; pkill kwrite; true", 15, 1.5)

# ---------------------------------------------------------------- light look
say("==> Light look")
sh("fendaros-apply-theme --light", 30, 6)
shot("16-desktop-light", "The desktop in the light look")
bg("dolphin --new-window ~", 6)
shot("17-files-light", "Files in the light look")
sh(closeall, 15, 1)
sh("fendaros-apply-theme --dark", 30, 6)

# ---------------------------------------------------------------- installer
say("==> Installer")
# root needs the absolute Wayland socket path (its own runtime directory differs)
bg("sudo -E env WAYLAND_DISPLAY=$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY calamares", 15)
shot("20-installer-welcome", "Installer: welcome")
for i, (name, title) in enumerate([("21-installer-location", "Installer: location"),
                                     ("22-installer-keyboard", "Installer: keyboard"),
                                     ("23-installer-disk", "Installer: disk (erase, alongside Windows, encrypt)"),
                                     ("24-installer-user", "Installer: your account")]):
    key("alt-n")
    time.sleep(4)
    if name == "23-installer-disk":
        key("alt-e")       # "Erase disk", so Next works on the empty virtual disk
        time.sleep(2)
    shot(name, title)
sh("sudo pkill -f calamares; true", 15, 2)

# ---------------------------------------------------------------- lock and login
say("==> Lock and login screens")
sh("dbus-send --session --type=method_call --dest=org.freedesktop.ScreenSaver /ScreenSaver org.freedesktop.ScreenSaver.Lock", 15, 5)
shot("25-lock-screen", "Lock screen")
key("ctrl")
time.sleep(2.5)
shot("26-lock-screen-password", "Lock screen: your picture and the password field (or look at the camera, with face unlock on)")
for k in ["l", "i", "v", "e", "ret"]:    # the live session's password
    key(k)
time.sleep(5)
key("ctrl-alt-delete")
time.sleep(4)
shot("27-logout", "Log out / restart / shut down (Ctrl+Alt+Del)")
key("esc")
time.sleep(1)
# Show the login screen: switch off the live session's automatic login, restart SDDM.
sh("sudo sh -c \"sed -i 's/^User=/#User=/' /etc/sddm.conf /etc/sddm.conf.d/*.conf 2>/dev/null; systemctl restart sddm\"", 30, 15)
key("ctrl")
time.sleep(3)
shot("28-login-screen", "Login screen")

# ---------------------------------------------------------------- done
finish()
