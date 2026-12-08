# FendarOS

**A modern Linux experience.** FendarOS is a Debian 13 based operating system with a glass-smooth KDE Plasma desktop, Windows app support, Windows Hello-style face unlock, security on by default, and sealed virtual machines for running Windows or any other OS.

![FendarOS](docs/screens/brand.png)

![The FendarOS live desktop](docs/screens/live-desktop.png)

*The live desktop, as captured by the automatic boot test in a virtual machine: glass top bar, floating dock, "Install FendarOS" on the desktop.*

| Installer USB boot menu | Installed system's boot menu |
| --- | --- |
| ![](docs/screens/live-boot-menu.png) | ![](docs/screens/boot-menu.png) |

| Boot animation | Disk unlock | After login |
| --- | --- | --- |
| ![](docs/screens/boot-animation.png) | ![](docs/screens/disk-unlock.png) | ![](docs/screens/login-splash.png) |

*All real renders: boot menus from GRUB in a virtual machine, the boot animation from Plymouth, the splash from Qt. Every release includes a new desktop screenshot from the automatic boot test.*

## What you get

| | |
| --- | --- |
| **Desktop** | KDE Plasma 6 on Wayland, in FendarOS violet on near-black. A slim glass top bar (Start, app menu, tray, battery, Search, Control Center, "Tue 8 Dec 23:36" clock) and a floating, centred dock. Frosted blur behind panels, menus and apps, red/yellow/green window buttons on the left, a "genie" minimise animation and quick animations. Dark and light looks. |
| **Start and all apps** | FendarOS Start (Win key): search apps, files and settings, pinned apps, recent files, all apps A to Z, and your picture with Settings, Lock and Power. The dock's first button (Win+A) opens every app full screen, over the blurred desktop. |
| **Control Center** | One button at the top right, as in macOS Tahoe: Wi-Fi, Bluetooth, Airplane Mode, Focus (do not disturb), Dark Mode, a screenshot button, screen brightness, sound (and which speakers to use) and what's playing. The battery has its own menu with time left and Energy Mode (Low Power, Automatic, High Power). Volume and brightness pop-ups show just above the dock. |
| **Lock and login screens** | A big clock over your wallpaper; touch a key and your picture and a glass password field appear over a blurred background. With face unlock on, it says "Look at the camera" and unlocks by itself. Built-in profile pictures, or your own photo. |
| **Feels familiar** | Windows shortcuts (Win+E Files, Win+I Settings, Win+Tab all windows, Win+D desktop, Win+L lock, Win+Shift+S screenshot, Win+↑/↓, Ctrl+Shift+Esc, Alt+Tab) and MacBook touchpad behaviour (tap to click, natural two-finger scrolling, two-finger right click, three fingers up for all windows, four-finger pinch for Start, swipe to switch desktops, swipe back/forward in the browser). |
| **Start-up** | Themed boot menu; animated boot screen with the chrome F, a filling violet bar and a mountain night scene (with a matching disk-encryption prompt); FendarOS login screen and splash. |
| **Windows apps** | Wine (64- and 32-bit): double-click an `.exe` or `.msi` to run it. Bottles (one click in FendarOS Welcome) keeps each Windows app in its own sealed "bottle". |
| **Face unlock** | Howdy with your laptop's Windows Hello infrared camera: sign in, unlock the screen and approve admin prompts by looking at the camera. Includes the IR-light helper many cameras need on Linux. |
| **Privacy tools** | Passwords (KeePassXC, offline; its Firefox add-on spots sign-in forms and fills them), Metadata Cleaner, Tor Browser, OnionShare, VPN support (WireGuard, OpenVPN; Proton VPN free in one click), System Restore (Timeshift snapshots), Cleaner (BleachBit). Firefox: HTTPS-only, strict tracker blocking, no telemetry. |
| **Share & mirror** | Nearby Share: Android's built-in Quick Share, and LocalSend for iPhone, iPad and Mac (one click to add). Screen Mirroring: iPhone, iPad and Mac show their screen on FendarOS with their own Screen Mirroring button (AirPlay). Android Screen (scrcpy), Cast to TV (Miracast/Chromecast), Phone Link (KDE Connect). |
| **Tablet and touch** | Tablet mode switches on when a 2-in-1 folds back; the screen turns with it; an on-screen keyboard comes up for text fields (and from Control Center). |
| **Battery and sleep** | Battery health in the battery menu; Battery Protection (stop at 80% and run from the charger) on laptops that allow it, with the BIOS setting to use on those that don't (e.g. HP). Sleep, then hibernate after an hour on battery, where the PC can hibernate: no power used. |
| **Sounds** | Calm FendarOS sounds: a startup chime, a glass tap for notifications, a chime when the charger is plugged in (original sounds, not Apple's). |
| **Updates** | FendarOS's own parts update like everything else, in App Store → Updates, from FendarOS's signed update source. |
| **Security** | Firewall on (everything incoming blocked; only the sharing features above are open, and only to the local network), AppArmor, hardened kernel and network settings, automatic security updates, firmware updates, Wi-Fi address privacy, optional full-disk encryption in the installer, Secure Boot support through Debian's signed boot loader. |
| **Isolated spaces** | Virtual Machine Manager (KVM) with TPM 2.0 and Secure Boot firmware, ready for Windows 11. Distrobox and Podman for other Linux systems in containers. Nothing done inside them can change FendarOS. |
| **Apps** | Simple names, in menus and window titles: Files, Terminal, App Store, Settings, Web Browser (Firefox), Text Editor, Documents, Photos, Videos, Archives, Calculator, Screenshot, Disks, System Monitor, Passwords, Wallet, System Restore, Cleaner, Virtual Machines. Searching an app's original name (e.g. "Dolphin") still finds it. LibreOffice, Spotify, VS Code, Steam and thousands more are one click away in the App Store. |
| **Light and smooth** | Compressed RAM swap (zram), SSD trim, Intel thermal control and video decoding, light file indexing. |

## Get FendarOS

### Option 1: the installer ISO (recommended)

1. Download the newest release from this repository's **Releases** page: both `FendarOS-1.0-amd64.iso.part0` and `.part1`. Join them as `HOW-TO-JOIN.txt` explains (GitHub limits single files to 2 GB). On Windows, in Command Prompt in your Downloads folder:
   ```
   copy /b FendarOS-1.0-amd64.iso.part0 + FendarOS-1.0-amd64.iso.part1 FendarOS-1.0-amd64.iso
   ```
2. Write it to a USB stick (8 GB or more) with [Rufus](https://rufus.ie) or [balenaEtcher](https://etcher.balena.io). In Rufus, keep "GPT" and "UEFI".
3. Back up your files. Then boot the PC from the USB stick (often F12, F9 or Esc at power-on).
4. Pick **Try or install FendarOS**. Look around, then click **Install FendarOS** in the dock.
   - To keep Windows: choose **Install alongside**. You'll pick Windows or FendarOS at every start.
   - Tick **Encrypt system** if you want full-disk encryption.
5. After the restart, **Welcome** opens. Add your picture and set up face unlock, Windows apps and virtual machines there.

Try it in a virtual machine first (VirtualBox, VMware or virt-manager, with 4 GB RAM and 40 GB disk). That way nothing on your PC changes.

### Option 2: turn an existing Debian 13 into FendarOS

Install Debian 13 from [debian.org](https://www.debian.org/download). At "Software selection", untick everything except **standard system utilities**. Then run:

```bash
sudo apt install git
git clone https://github.com/<your-account>/FendarOS
cd FendarOS
./install.sh
```

This takes 30 to 60 minutes. Options: `--light` (light look by default), `--no-face`, `--no-windows`, `--no-vm`. You can safely run it again. If a part fails (for example a download), the rest still installs and the summary tells you what to retry.

## Using it

- **Welcome** (in Start): your picture, dark/light look, face unlock, Windows apps and virtual machines, and a guide to the shortcuts and touchpad gestures.
- **Face unlock:** run `fendaros-face setup`. At the login or lock screen, press Enter and look at the camera. Your password always works too. Other commands: `fendaros-face add | on | off | remove | status`.
- **Windows 11 in a VM:** open Virtual Machine Manager, then New VM → pick the Windows 11 ISO. TPM and Secure Boot are added automatically.
- **Look:** `fendaros-apply-theme --dark`, `--light`, or `--layout` (restores the top bar and dock).
- **Updates:** App Store → Updates installs new FendarOS builds along with Debian's updates. A system installed before the update source existed joins it once with:
  `curl -fsSL https://raw.githubusercontent.com/ABdullahMuhammad18/FendarOS/apt/join.sh | sudo bash`
- **Desktop icons:** Control Center → Desktop Icons hides or shows them all (or `fendaros-desktop-icons hide|show`).

## Honest limits

- **Windows apps:** many programs and games run, but not all. Anti-cheat games, the newest Microsoft Office and Adobe apps, and drivers usually don't. For those, use a Windows 11 virtual machine or keep Windows alongside.
- **Face unlock:** this is safe only with an infrared (Windows Hello) camera. A normal webcam can be fooled by a photo. Logging in by face doesn't unlock KDE Wallet, so apps that store passwords there may ask once. Face unlock can't unlock an encrypted disk at power-on.
- **Look:** FendarOS borrows ideas from macOS Tahoe and Windows 11 (glass, traffic-light buttons, a centred dock). It isn't a copy of either, and it doesn't use their logos, icons or wallpapers.
- **Hardware:** built and tested for Intel graphics. AMD works with the included drivers. NVIDIA cards need the proprietary driver from Debian's `nvidia-driver` package for smooth blur.
- The boot menu still names the system "Debian GNU/Linux", because Debian's Secure Boot loader needs that name to start.
- If your PC won't start from the USB stick, turn off Secure Boot in its firmware settings while installing.
- **AirDrop:** Apple's AirDrop needs an Apple-only Wi-Fi mode that Linux Wi-Fi drivers don't support. Quick Share (Android) and LocalSend (iPhone, iPad, Mac) are the working alternatives.
- **Sleep without battery drain:** hibernation needs the swap the installer offers ("swap with hibernate") and Secure Boot off; Linux blocks hibernation while Secure Boot is on. Without it, sleep stays ordinary sleep, which uses a little power.
- **Battery Protection** needs a laptop that lets Linux set a charge limit (Lenovo, ASUS, Dell, Framework, Samsung, Huawei, LG, System76 and others). HP keeps it in the BIOS: F10 → Battery Health Manager.

## Build it yourself

Every push to `main` runs [`.github/workflows/build-iso.yml`](.github/workflows/build-iso.yml) on GitHub's free servers:

1. Quick checks: shellcheck, configs, the Plasma layout script, QML, and the boot animation rendered with the real Plymouth.
2. `install.sh` on a fresh Debian 13.
3. The ISO build (live-build in a Debian 13 container).
4. A boot test in a virtual machine: it must reach the login screen and the live desktop. Screenshots are saved.
5. A GitHub release with the ISO.

Keep the repository **public**: GitHub then gives it unlimited free build minutes and storage.

To build locally on Debian 13 (about 30 GB free disk space, 1 to 2 hours): `sudo ./build-iso.sh`. The ISO lands in `output/`.

| Path | What it is |
| --- | --- |
| `fendaros/setup.sh` | Turns Debian 13 into FendarOS. Used by `install.sh` and by the ISO build. |
| `fendaros/packages/*.list` | Package lists. A `!` marks a must-have package. |
| `fendaros/files/` | Files copied onto the system: theme, boot screen, login screen, settings, tools. |
| `fendaros/calamares/` | Installer branding, steps and slideshow. |
| `iso/` | live-build configuration for the ISO. |
| `art/` | Logo sources (`logo.svg` app icon, `mark.svg` bare F) and the script that renders every image (`python3 art/generate.py`). |
| `tests/` | Checks used locally and in CI. |

## Credits

FendarOS is built on Debian, KDE Plasma, MacTahoe-kde by vinceliuice, Howdy, linux-enable-ir-emitter, Wine, Papirus icons and the Inter font. The apps keep their credits in their About windows; [NOTICE.md](NOTICE.md) lists which app is behind each simple name, and the licenses. FendarOS is an independent project, not affiliated with Debian, KDE, Microsoft or Apple.
