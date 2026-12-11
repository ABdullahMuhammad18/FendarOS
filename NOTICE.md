# Third-party parts

FendarOS's own scripts, configuration and artwork are licensed under the GNU GPL v3 or later (see `LICENSE`).
FendarOS is an independent project. It is not affiliated with Debian, KDE, Microsoft or Apple.

## Names shown in FendarOS

FendarOS gives the apps it includes simple names in its menus and dock. They are
still the original projects, credited in each app's About window:

| Shown as | The app is |
| --- | --- |
| Files | Dolphin (KDE) |
| Terminal | Konsole (KDE) |
| App Store | Discover (KDE) |
| Settings | System Settings (KDE) |
| System Info | Info Center (KDE) |
| System Monitor | System Monitor (KDE) |
| Text Editor | KWrite (KDE) |
| Code Editor | Kate (KDE) |
| Phone Link | KDE Connect (KDE) |
| Find Files | KFind (KDE) |
| Help | KDE Help Center |
| Documents | Okular (KDE) |
| Photos | Gwenview (KDE) |
| Videos | Haruna |
| Archives | Ark (KDE) |
| Calculator | KCalc (KDE) |
| Screenshot | Spectacle (KDE) |
| Disks | KDE Partition Manager |
| Passwords | KWallet Manager (KDE) |
| Web Browser | Firefox ESR (Mozilla, as packaged by Debian) |
| Virtual Machines | Virtual Machine Manager (virt-manager) |
| Resource Monitor | btop |
| FendarOS installer | Calamares |

The same names appear in window titles ("Home — Files") for English sessions,
through a small FendarOS translation catalog (`/usr/share/locale/en@fendaros`) that
renames only the apps; other languages keep their own translations.

The system calls itself FendarOS; underneath it is Debian 13, and `ID=debian` is
kept so software made for Debian keeps working. Debian's own system description
stays in `/usr/lib/os-release.debian`.

## Licenses

FendarOS installs these projects; their licenses apply to them:

| Part | Where it comes from | License |
| --- | --- | --- |
| Debian 13 "trixie" and all its packages | debian.org | Various free licenses (see each package) |
| KDE Plasma 6 | Debian packages | GPL/LGPL |
| MacTahoe-kde (glass Plasma style, Kvantum theme, traffic-light window decorations) | github.com/vinceliuice/MacTahoe-kde, pinned to commit `cbf6a1f` | GPL-3.0 / LGPL-3.0 |
| Howdy (face unlock) | github.com/boltgolt/howdy, tag `v3.0.2` | MIT |
| dlib (face recognition engine, built by Howdy's installer) | github.com/davisking/dlib | Boost Software License |
| linux-enable-ir-emitter | github.com/EmixamPP/linux-enable-ir-emitter, release 7.0.0 | MIT |
| FendarOS lock screen (`LockScreenUi.qml`) | based on Plasma's lock screen (plasma-desktop); Plasma's original is kept as `LockScreenUi.qml.debian` | GPL-2.0-or-later |
| FendarOS login screen (SDDM theme `fendaros`) | based on Plasma's Breeze login theme | LGPL-2.0-or-later |
| FendarOS Start (`org.fendaros.launcher`) | uses Plasma's launcher models, like Kickoff and the Application Dashboard | GPL-2.0-or-later |
| FendarOS Control Center, Battery and Search (`org.fendaros.controlcenter`, `.battery`, `.search`) | use Plasma's network, Bluetooth (BluezQt), PowerDevil, audio (plasma-pa), MPRIS and notification modules, like Plasma's own applets | GPL-2.0-or-later |
| FendarOS power screen (look-and-feel `logout/`) | written for Plasma's logout greeter interface; `timer.js` copied from Plasma's Breeze look-and-feel | GPL-2.0-or-later |
| FendarOS volume/brightness pop-up (look-and-feel `osd/`) | `Osd.qml` copied from Plasma's Breeze look-and-feel; new `OsdItem.qml` | GPL-2.0-or-later |
| KZones (snap layouts, `/usr/share/kwin/scripts/kzones`) | github.com/gerritdevriese/kzones, version 0.9.3, commit `e261b5f`; FendarOS changed its default shortcuts (Win+Z for the zones; Win+arrows and Win+Space left to Plasma) | GPL-3.0 |
| FendarOS sounds (`/usr/share/sounds/fendaros`) | original, synthesised by `art/sounds.py`; the birthday tune is the traditional melody (public domain) | GPL-3.0-or-later |
| Start-up screen firmware logo (not included, read on each PC) | the PC maker's own start-up logo, read from that PC's firmware (ACPI BGRT) by `fendaros-boot-screens` and kept only in that PC's start-up screen | the PC maker's trademark; FendarOS neither ships nor changes it |
| Assistant engine (not included, downloaded by `fendaros-assistant` when asked) | llama.cpp, github.com/ggml-org/llama.cpp, the CPU build of the release named in `/usr/share/fendaros/assistant/brain.conf` | MIT |
| Assistant models (not included, downloaded by `fendaros-assistant` when asked) | Qwen3.5 2B / 4B by the Qwen team, GGUF files from huggingface.co/unsloth | Apache-2.0 |
| Assistant speech engine (not included, downloaded by `fendaros-assistant` the first time you talk to it) | whisper.cpp, github.com/ggml-org/whisper.cpp, release v1.9.3, built for FendarOS by `.github/workflows/assistant-engines.yml` and kept on this repository's `assistant-engines` release | MIT |
| Assistant speech model (not included, downloaded with the speech engine) | OpenAI Whisper "base", as converted by whisper.cpp (`ggml-base.bin` from huggingface.co/ggerganov/whisper.cpp) | MIT |
| More FendarOS sounds (`/usr/share/sounds/fendaros-marimba`, `-crystal`, `-retro`, `fendaros-tones`) and wallpapers (`/usr/share/wallpapers/FendarOS-*`) | original, made by `art/sounds.py` and `art/generate.py` | GPL-3.0-or-later (sounds); CC-BY-SA-4.0 (wallpapers) |
| Weather in Widgets (data, not included) | Open-Meteo (open-meteo.com), asked for the forecast of your rough area (about 1 km) at most every 30 minutes; no account and nothing about you is sent | Open-Meteo data: CC-BY 4.0 |
| Automatic time zone (data, not included) | ipinfo.io, or ipapi.co if that does not answer: asked which time zone your internet connection is in when the network changes (at most every 10 minutes); can be switched off in the Security Center | their terms of service |
| One-click apps in Welcome (not included, installed from Flathub when asked): Packet (Quick Share), LocalSend, Proton VPN (community build of Proton's open-source app), Bottles | flathub.org | their own licenses (GPL / Apache / MIT) |
| dlib face models (downloaded by `fendaros-face`) | github.com/davisking/dlib-models, pinned to commit `fd81b63` | CC0 / see the dlib-models repository |
| Papirus icons | Debian package `papirus-icon-theme` | GPL-3.0 |
| Inter font (also built into the GRUB menu fonts) | Debian package `fonts-inter` | SIL Open Font License 1.1 |
| Wine, Bottles | Debian package / Flathub | LGPL-2.1+ / GPL-3.0 |
