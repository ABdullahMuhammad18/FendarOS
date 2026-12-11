#!/bin/bash
# The steps of tests/preview.sh, run as the test user inside a D-Bus session.
set -u
OUT="$1"
GREET=/usr/lib/x86_64-linux-gnu/libexec/kscreenlocker_greet

shot() { import -window root "$OUT/$1.png" && echo "  picture $1"; }
title() { echo "$1: $(xdotool getactivewindow getwindowname 2>/dev/null)" | tee -a "$OUT/titles.txt"; }
step() { echo; echo "==> $*"; }

echo "LANGUAGE=$LANGUAGE" | tee "$OUT/env.txt"
: > "$OUT/titles.txt"
kbuildsycoca6 > "$OUT/sycoca.log" 2>&1 || true
fendaros-apply-theme --once > "$OUT/apply-theme.log" 2>&1 || true

kwin_x11 --replace > "$OUT/kwin.log" 2>&1 &
sleep 6
# What the Plasma session normally starts: global shortcuts and activities (Start's pinned apps).
for d in kglobalacceld kactivitymanagerd; do
    bin="$(find /usr/lib/x86_64-linux-gnu/libexec /usr/libexec /usr/bin -name "$d" -type f 2>/dev/null | head -1)"
    if [[ -n "$bin" ]]; then "$bin" > "$OUT/$d.log" 2>&1 & fi
done
sleep 2

# Something for the lock screen and Control Center to show: a speaker
# (PulseAudio's dummy output) and a pretend song playing.
pulseaudio --start --exit-idle-time=-1 > "$OUT/pulseaudio.log" 2>&1 || true
python3 "$(dirname "$0")/fake-player.py" > "$OUT/fake-player.log" 2>&1 &
sleep 2

step "Lock screen"
QT_LOGGING_RULES="qml.debug=true;js.debug=true" "$GREET" --testing > "$OUT/lock.log" 2>&1 &
p=$!
sleep 8
shot 01-lock-clock
xdotool mousemove 900 500; sleep 0.3; xdotool mousemove 960 540
sleep 0.4
shot 02a-lock-password-0.4s
sleep 2.1
shot 02-lock-password
xdotool type --delay 60 "not-the-password"; xdotool key Return
sleep 1.2
shot 03-lock-wrong-password
kill $p 2>/dev/null; sleep 1

step "Lock screen: the right password"
# the unlock animation, then the lock screen must end by itself
QT_LOGGING_RULES="qml.debug=true;js.debug=true;kscreenlocker*.debug=true" "$GREET" --testing > "$OUT/lock-unlock.log" 2>&1 &
p=$!
sleep 7
xdotool mousemove 960 540; sleep 0.3; xdotool mousemove 900 560
sleep 1.5
xdotool type --delay 60 "$(id -un)"; xdotool key Return
sleep 0.35
shot 03b-lock-unlocking
sleep 3
if kill -0 $p 2>/dev/null; then echo "lock screen still open after the right password" | tee "$OUT/unlock.txt"; else echo "lock screen unlocked" | tee "$OUT/unlock.txt"; fi
kill $p 2>/dev/null; sleep 1
grep -iE "\.qml.*(error|is not a type|unavailable|not installed|ReferenceError|TypeError)" "$OUT/lock.log" | head -20 || true

step "Lock screen with face unlock on"
sudo install -D -m 644 /usr/share/fendaros/auth-marker.png /etc/fendaros/auth/face.png
"$GREET" --testing > "$OUT/lock-face.log" 2>&1 &
p=$!
sleep 7
xdotool mousemove 960 540; sleep 0.3; xdotool mousemove 900 560
sleep 2.5
shot 04-lock-face-unlock
kill $p 2>/dev/null; sleep 1
sudo rm -f /etc/fendaros/auth/face.png

step "Login screen (it fades in from the start-up screen)"
sddm-greeter-qt6 --test-mode --theme /usr/share/sddm/themes/fendaros > "$OUT/login.log" 2>&1 &
p=$!
for i in 1 2 3 4 5 6; do sleep 0.35; shot "05a-login-handoff-$i"; done
sleep 6
shot 05-login
xdotool mousemove 960 540
xdotool type --delay 60 "abc"
sleep 1
shot 06-login-typing
kill $p 2>/dev/null; sleep 1

step "Desktop"
plasmashell > "$OUT/plasmashell.log" 2>&1 &
sleep 30
shot 10-desktop
step "Top bar: Control Center, battery, volume and brightness pop-ups"
# Test-only shortcuts for the two menus, and a made-up battery (no battery here).
js='var ps = panels(); for (var i = 0; i < ps.length; ++i) { var ws = ps[i].widgets(); for (var j = 0; j < ws.length; ++j) { var w = ws[j]; print(ps[i].location + " " + w.type); if (w.type == "org.fendaros.controlcenter") w.globalShortcut = "Meta+F11"; if (w.type == "org.fendaros.battery") { w.currentConfigGroup = ["General"]; w.writeConfig("demo", true); w.globalShortcut = "Meta+F12"; } } }'
qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$js" > "$OUT/panels.txt" 2>&1
cat "$OUT/panels.txt"
sleep 3
shot 10b-top-bar
xdotool key super+F11; sleep 3
shot 10c-control-center
xdotool key Escape; sleep 1
xdotool key super+F12; sleep 3
shot 10d-battery-menu
xdotool key Escape; sleep 1
qdbus6 org.kde.plasmashell /org/kde/osdService org.kde.osdService.volumeChanged 55 100 > /dev/null 2>&1; sleep 0.6
shot 10e-volume-osd
sleep 2.5
qdbus6 org.kde.plasmashell /org/kde/osdService org.kde.osdService.brightnessChanged 70 > /dev/null 2>&1; sleep 0.6
shot 10f-brightness-osd
sleep 2.5
grep -iE "fendaros|controlcenter|battery|qml" "$OUT/plasmashell.log" | grep -iE "error|warn|fail|not (a|installed)|undefined|cannot" | head -60 > "$OUT/plasmashell-fendaros-errors.txt" || true

qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.activateLauncherMenu > /dev/null 2>&1
sleep 3
shot 11-start-menu
xdotool key Escape; sleep 1
xdotool key super+a; sleep 3
shot 12-app-grid
xdotool key Escape; sleep 1
xdotool key alt+F1; sleep 3
shot 13-start-menu-alt-f1
xdotool type --delay 80 "term"; sleep 3
shot 14-start-menu-search
xdotool key Escape; sleep 0.5; xdotool key Escape; sleep 1
xdotool key super+e; sleep 7
title "Win+E"
shot 15-win-e
pkill -f dolphin; sleep 1

step "Search, like Spotlight (Win+S)"
krunner > "$OUT/krunner.log" 2>&1 &
p=$!
sleep 4
xdotool type --delay 90 "term"; sleep 3
shot 17-search
kill $p 2>/dev/null; sleep 1

step "Power screen (Ctrl+Alt+Del, and Shut Down from Start)"
greeter="$(find /usr/lib/x86_64-linux-gnu/libexec /usr/libexec -name ksmserver-logout-greeter -type f 2>/dev/null | head -1)"
if [[ -n "$greeter" ]]; then
    "$greeter" --windowed > "$OUT/power.log" 2>&1 &
    p=$!
    sleep 6
    shot 16-power-screen
    kill $p 2>/dev/null; sleep 1
    "$greeter" > "$OUT/power-shutdown.log" 2>&1 &
    p=$!
    sleep 3
    qdbus6 org.kde.LogoutPrompt /LogoutPrompt org.kde.LogoutPrompt.promptShutDown > /dev/null 2>&1
    sleep 4
    shot 16b-power-shut-down
    kill $p 2>/dev/null; sleep 1
fi

step "Apps and their window titles"
for app in "dolphin --new-window $HOME" konsole systemsettings kinfocenter kwrite "plasma-discover"; do
    name="${app%% *}"
    $app > "$OUT/app-$name.log" 2>&1 &
    p=$!
    sleep 9
    title "$name"
    shot "20-$name"
    kill $p 2>/dev/null; sleep 1
done

step "Settings: profile picture"
systemsettings kcm_users > "$OUT/app-users.log" 2>&1 &
p=$!
sleep 8
shot 30-settings-users
kill $p 2>/dev/null

if command -v fendaros-welcome >/dev/null; then
    step "Welcome"
    fendaros-welcome > "$OUT/app-welcome.log" 2>&1 &
    p=$!
    sleep 8
    shot 40-welcome
    kill $p 2>/dev/null; sleep 1
    for page in privacy share new; do
        fendaros-welcome --page "$page" > "$OUT/app-welcome-$page.log" 2>&1 &
        p=$!
        sleep 7
        shot "41-welcome-$page"
        kill $p 2>/dev/null; sleep 1
    done
fi

step "Snap layouts: drag a window to the top"
{ echo "kzones loaded: $(qdbus6 org.kde.KWin /Scripting org.kde.kwin.Scripting.isScriptLoaded kzones 2>&1)"
  echo "auto dark mode: $(fendaros-auto-theme status) / $(fendaros-auto-theme times)"
  systemctl --user list-timers --all 2>&1 | grep -i fendaros
  for f in /etc/xdg/autostart/*; do case "${f,,}" in *deja*|*quickshare*) echo "$f";; esac; done
  grep -h -i "OnlyShowIn\|^Exec" /etc/xdg/autostart/*DejaDup* 2>/dev/null
} > "$OUT/new-features.txt" 2>&1
cat "$OUT/new-features.txt"
kwrite > "$OUT/app-snap.log" 2>&1 &
p=$!
sleep 8
wid="$(xdotool search --onlyvisible --class kwrite 2>/dev/null | head -1)"
if [[ -n "$wid" ]]; then
    xdotool windowsize "$wid" 900 600; xdotool windowmove "$wid" 400 300; sleep 1
    eval "$(xdotool getwindowgeometry --shell "$wid")"
    xdotool mousemove $((X + WIDTH / 2)) $((Y - 12)); sleep 0.4
    xdotool mousedown 1; sleep 0.4
    for yy in 280 220 160 100 50 20 6 2; do xdotool mousemove 960 "$yy"; sleep 0.15; done
    sleep 1.2
    shot 18-snap-layouts
    # the layouts bar peeks out at the top; on it, it opens: drop on a zone
    for yy in 20 30 38; do xdotool mousemove 960 "$yy"; sleep 0.3; done
    sleep 0.8
    shot 18b-snap-layouts-pick
    xdotool mousemove 900 70; sleep 0.8
    xdotool mouseup 1; sleep 1.5
    shot 18c-snapped
fi
kill $p 2>/dev/null; sleep 1

step "Update pop-up (pretend FendarOS was just updated)"
if grep -q '^BUILD="[0-9]' /etc/fendaros-release; then
    mkdir -p "$HOME/.local/state/fendaros"; echo 1 > "$HOME/.local/state/fendaros/seen-build"
    fendaros-update-notify > "$OUT/update-notify.log" 2>&1 &
    sleep 3
    shot 19-update-popup
fi

step "Birthday: the lock screen greets you, then the celebration"
mkdir -p "$HOME/.config/fendaros"
printf 'name=Alex Morgan\nbirthday=1998-%s\n' "$(date +%m-%d)" > "$HOME/.config/fendaros/me"
fendaros-birthday status > "$OUT/birthday.txt" 2>&1
mkdir -p "$HOME/.local/state/fendaros"; date +%Y > "$HOME/.local/state/fendaros/birthday-celebrated"   # check: only the lock screen mark
fendaros-birthday check >> "$OUT/birthday.txt" 2>&1
ls -l "$HOME/.cache/fendaros/" >> "$OUT/birthday.txt" 2>&1
cat "$OUT/birthday.txt"
"$GREET" --testing > "$OUT/lock-birthday.log" 2>&1 &
p=$!
sleep 7
shot 05-lock-birthday
kill $p 2>/dev/null; sleep 1
fendaros-birthday celebrate > "$OUT/celebrate.log" 2>&1 &
p=$!
sleep 1.6
shot 06a-birthday-hello
sleep 3
shot 06b-birthday-cake
xdotool key space
sleep 2.4
shot 06c-birthday-party
sleep 3
shot 06d-birthday-party-later
xdotool key space; sleep 1.5
if kill -0 $p 2>/dev/null; then echo "celebration still open after Thank you" | tee -a "$OUT/birthday.txt"; kill $p; fi
rm -f "$HOME/.config/fendaros/me" "$HOME/.cache/fendaros/birthday-today.png" "$HOME/.local/state/fendaros/birthday-celebrated"

step "Screen Time"
# last week and the days before today, made up; today is counted live
python3 - <<'PY'
import datetime as dt, json, os, random
d = os.path.expanduser("~/.local/share/fendaros/screentime"); os.makedirs(d, exist_ok=True)
today = dt.date.today()
apps = {"firefox": 5400, "org.kde.konsole": 2400, "org.kde.dolphin": 1300, "libreoffice-writer": 3100, "org.kde.kwrite": 600}
for back in range(1, 10):
    day = today - dt.timedelta(days=back)
    f = os.path.join(d, f"{day.isoformat()}.json")
    if not os.path.exists(f):
        k = random.uniform(0.4, 1.3)
        hours = [0] * 24
        for h in range(9, 22): hours[h] = int(random.uniform(600, 3000) * k)
        json.dump({"apps": {a: int(v * k) for a, v in apps.items()}, "hours": hours}, open(f, "w"))
PY
busctl --user call org.fendaros.ScreenTime /org/fendaros/ScreenTime org.fendaros.ScreenTime Today > "$OUT/screentime-today.txt" 2>&1
fendaros-screentime --print >> "$OUT/screentime-today.txt" 2>&1
head -c 600 "$OUT/screentime-today.txt"; echo
fendaros-screentime > "$OUT/screentime.log" 2>&1 &
p=$!
sleep 6
shot 21-screen-time
xdotool key ctrl+Tab 2>/dev/null; sleep 0.5
kill $p 2>/dev/null
fendaros-screentime --week > "$OUT/screentime-week.log" 2>&1 &
p=$!
sleep 6
shot 21b-screen-time-week
kill $p 2>/dev/null; sleep 1

step "App limits and Downtime"
mkdir -p "$HOME/.config/fendaros"
printf '{"apps":[{"name":"Firefox","ids":["firefox","firefox-esr"],"minutes":60}],"downtime":{"on":true,"from":"22:00","to":"07:00","allowed":["org.kde.konsole"]},"known":[]}\n' > "$HOME/.config/fendaros/screentime.json"
fendaros-screentime --limits > "$OUT/screentime-limits.log" 2>&1 &
p=$!
sleep 6
shot 21c-screen-time-limits
kill $p 2>/dev/null; sleep 1
for k in limit downtime; do
    fendaros-timesup --preview --kind $k --app Firefox --minutes 60 --until 07:00 > "$OUT/timesup-$k.log" 2>&1 &
    p=$!
    sleep 4
    shot "21d-times-up-$k"
    kill $p 2>/dev/null; sleep 1
done
rm -f "$HOME/.config/fendaros/screentime.json"

step "Widgets (Win+W) and clipboard history (Win+V)"
{ echo "== where am I (for the weather)"; sudo fendaros-timezone check --force; fendaros-timezone status
  echo "== widgets"; timeout 60 fendaros-widgets --print; } > "$OUT/widgets.txt" 2>&1
head -c 1500 "$OUT/widgets.txt"; echo
fendaros-widgets > "$OUT/widgets-window.log" 2>&1 &
p=$!
sleep 8
shot 25a-widgets
kill $p 2>/dev/null; sleep 1
fendaros-widgets --preview > "$OUT/widgets-preview.log" 2>&1 &
p=$!
sleep 6
shot 25b-widgets-sample
kill $p 2>/dev/null; sleep 1
fendaros-clipboard --print > "$OUT/clipboard.txt" 2>&1
fendaros-clipboard --preview > "$OUT/clipboard-window.log" 2>&1 &
p=$!
sleep 5
shot 26-clipboard
kill $p 2>/dev/null; sleep 1

step "Themes: colours, wallpapers, sounds"
fendaros-themes > "$OUT/themes.log" 2>&1 &
p=$!
sleep 7
shot 27a-themes
kill $p 2>/dev/null; sleep 1
{ echo "== ocean"; fendaros-apply-theme --accent ocean; grep -E "^(ColorScheme|AccentColor)=" "$HOME/.config/kdeglobals"
  grep -A2 "^\[Colors:Selection\]" "$HOME/.config/kdeglobals"; find "$HOME/.config/Kvantum" -type f
  cat "$HOME/.config/Kvantum/kvantum.kvconfig"; ls "$HOME/.local/share/color-schemes/" "$HOME/.config/Kvantum/"
  echo "== sounds"; fendaros-themes --sounds fendaros-marimba bubble; grep -A3 "^\[Sounds\]" "$HOME/.config/kdeglobals"; ls -l "$HOME/.local/share/sounds/fendaros-custom/stereo/"
  echo "== state"; fendaros-themes --print; } > "$OUT/themes.txt" 2>&1
cat "$OUT/themes.txt"
grep -q "^ColorScheme=FendarOSOceanDark" "$HOME/.config/kdeglobals" || echo "FAIL: the Ocean colour theme was not applied" | tee -a "$OUT/themes.txt"
grep -q "^theme=FendarOSOceanDark" "$HOME/.config/Kvantum/kvantum.kvconfig" || echo "FAIL: the Ocean widget style was not applied" | tee -a "$OUT/themes.txt"
fendaros-themes > "$OUT/themes2.log" 2>&1 &
p=$!
sleep 7
shot 27b-themes-ocean
kill $p 2>/dev/null; sleep 1
fendaros-screentime > /dev/null 2>&1 &
p=$!
sleep 5
shot 27c-screen-time-ocean
kill $p 2>/dev/null; sleep 1
fendaros-apply-theme --accent violet > /dev/null 2>&1; fendaros-themes --sounds fendaros "" > /dev/null 2>&1

step "Security Center"
timeout 120 fendaros-security --print > "$OUT/security.txt" 2>&1
head -c 2500 "$OUT/security.txt"; echo
fendaros-security > "$OUT/security-window.log" 2>&1 &
p=$!
sleep 10
shot 28-security-center
kill $p 2>/dev/null; sleep 1

step "Talking to the Assistant: speech to text, offline"
{ echo "== download"; time timeout 900 fendaros-assistant --voice-download 2>&1 | tr '\r' '\n' | tail -n 3
  fendaros-assistant --status
  for said in "What is the weather like today" "Set a timer for ten minutes"; do
      espeak-ng -v en-us -s 150 -w /tmp/said.wav "$said" && ffmpeg -loglevel error -y -i /tmp/said.wav -ar 16000 -ac 1 /tmp/said16.wav
      echo "== said: $said"; echo "== heard: $(fendaros-assistant --transcribe /tmp/said16.wav)"
  done; } > "$OUT/voice.txt" 2>&1
cat "$OUT/voice.txt"
if grep -q "talking: ready" "$OUT/voice.txt"; then
    grep -qi "== heard:.*timer" "$OUT/voice.txt" || echo "FAIL: speech was not understood" | tee -a "$OUT/voice.txt"
else
    echo "SKIP: the speech engine is not published yet" | tee -a "$OUT/voice.txt"
fi

step "Assistant (Win+C): first start, the download, then questions"
fendaros-assistant > "$OUT/assistant-window.log" 2>&1 &
p=$!
sleep 6
shot 22a-assistant-first-start
kill $p 2>/dev/null; sleep 1
mkdir -p "$HOME/.config/fendaros"; printf '[assistant]\nmodel = quick\n' > "$HOME/.config/fendaros/assistant.conf"
{ echo "== checksums"; fendaros-assistant --checksums
  echo "== download"; time timeout 1500 fendaros-assistant --download 2>&1 | tr '\r' '\n' | tail -n 3
  echo "== status"; fendaros-assistant --status
  srv="$(find "$HOME/.local/share/fendaros/assistant" -name llama-server -type f | head -1)"
  echo "== engine: $srv"; ldd "$srv" | grep -i "not found"; "$srv" --version 2>&1 | tail -n 3
  echo "== questions"
  timeout 1200 fendaros-assistant --ask "Hi! Who are you and what can you do? ;; What is 18% of 3,450? ;; Set a timer for 2 minutes ;; How is my battery? ;; Open the text editor ;; Remind me at 17:30 to call home"
  echo "== timers"; systemctl --user list-timers --all 2>&1 | grep -i "fendaros-\(timer\|reminder\)"
  echo "== engine log"; tail -n 25 "$HOME/.local/share/fendaros/assistant/server.log"
} > "$OUT/assistant.txt" 2>&1
cat "$OUT/assistant.txt"
pkill -f kwrite 2>/dev/null
fendaros-assistant > "$OUT/assistant-window2.log" 2>&1 &
p=$!
sleep 8
shot 22b-assistant-ready
xdotool type --delay 40 "What is 18% of 3,450?"; xdotool key Return
sleep 90
shot 22c-assistant-answer
kill $p 2>/dev/null; sleep 1

step "Sign-out, shutdown and restart screen"
SHOTS="$OUT" LOGS="$OUT" bash "$(dirname "$0")/power-screen-test.sh" > "$OUT/power-screen.txt" 2>&1
# reduced motion: nothing moves; otherwise the line does
for m in still moving; do
    if [[ $m == still ]]; then export FENDAROS_REDUCED_MOTION=1; else unset FENDAROS_REDUCED_MOTION; fi
    fendaros-power-screen --preview --state shutting_down > "$OUT/power-preview-$m.log" 2>&1 &
    p=$!
    sleep 3
    import -window root "$OUT/.power-$m-a.png"; sleep 0.4; import -window root "$OUT/.power-$m-b.png"
    kill $p 2>/dev/null; sleep 0.5
    diff=$(compare -metric AE "$OUT/.power-$m-a.png" "$OUT/.power-$m-b.png" null: 2>&1 || true)
    if [[ $m == still && "$diff" == 0 ]] || [[ $m == moving && "$diff" != 0 ]]; then echo "PASS: $m ($diff pixels differ)"; else echo "FAIL: $m ($diff pixels differ)"; fi >> "$OUT/power-screen.txt"
    rm -f "$OUT/.power-$m-a.png" "$OUT/.power-$m-b.png"
done
unset FENDAROS_REDUCED_MOTION
cat "$OUT/power-screen.txt"

step "Auto-login: Welcome to FendarOS instead of the login screen"
sudo sh -c 'printf "[Autologin]\nUser=alex\nSession=plasma\n" > /etc/sddm.conf.d/zz-preview-autologin.conf && fendaros-boot-screens sync'
ls -l /var/lib/fendaros/boot/ > "$OUT/autologin.txt" 2>&1
ksplashqml --test --window org.fendaros.desktop > "$OUT/ksplash.log" 2>&1 &
p=$!
sleep 2.5
shot 24-autologin-welcome
kill $p 2>/dev/null; sleep 0.5
sudo sh -c 'rm -f /etc/sddm.conf.d/zz-preview-autologin.conf && fendaros-boot-screens sync'
[[ -e /var/lib/fendaros/boot/welcome.png ]] && echo "FAIL: welcome picture left after auto-login was turned off" >> "$OUT/autologin.txt"
cat "$OUT/autologin.txt"

step "Shortcut configuration"
{ echo "== kglobalshortcutsrc"; cat "$HOME/.config/kglobalshortcutsrc" 2>/dev/null; } > "$OUT/shortcuts.txt"
ls /usr/share/locale/en@fendaros/LC_MESSAGES/ > "$OUT/title-catalogs.txt" 2>&1
echo "done"
