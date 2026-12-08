// FendarOS desktop layout: a slim glass top bar (menu, app menu, tray, clock)
// and a floating, centred dock with the app launcher and pinned apps.
// Runs once when an account first logs in (or when the global theme is applied
// with "desktop and window layout").

function safeAdd(container, plugin) {
    try {
        var w = container.addWidget(plugin);
        return w ? w : null;
    } catch (e) {
        print("FendarOS layout: could not add " + plugin + ": " + e);
        return null;
    }
}

function setConfig(widget, group, key, value) {
    if (!widget) {
        return;
    }
    widget.currentConfigGroup = group;
    widget.writeConfig(key, value);
}

function hasApp(id) {
    try {
        return applicationExists(id);
    } catch (e) {
        return false;
    }
}

// The FendarOS mark appears once, at the top left (like the Apple menu), in one
// colour that follows the text colour. The dock's all-apps button has its own icon.
var logo = "/usr/share/fendaros/mark-symbolic.svg";
var appsIcon = "fendaros-apps";

// Sound, Bluetooth, brightness and media live in Control Center, and the
// battery has its own menu, so their tray icons are switched off. Listing them
// as "known" stops the tray from switching them back on.
var inControlCenter = ["org.kde.plasma.volume", "org.kde.plasma.bluetooth", "org.kde.plasma.brightness",
                       "org.kde.plasma.battery", "org.kde.plasma.mediacontroller"];

function asList(v) {
    if (!v) {
        return [];
    }
    if (typeof v === "string") {
        return v.length ? v.split(",") : [];
    }
    var out = [];
    for (var i = 0; i < v.length; ++i) {
        out.push(String(v[i]));
    }
    return out;
}

function tidyTray(trayWidget) {
    if (!trayWidget || typeof desktopById !== "function") {
        return;
    }
    trayWidget.currentConfigGroup = [];
    var id = trayWidget.readConfig("SystrayContainmentId");
    var tray = id ? desktopById(id) : null;
    if (!tray) {
        print("FendarOS layout: system tray containment not found");
        return;
    }
    tray.currentConfigGroup = ["General"];
    var known = asList(tray.readConfig("knownItems"));
    var extra = asList(tray.readConfig("extraItems"));
    for (var i = 0; i < inControlCenter.length; ++i) {
        if (known.indexOf(inControlCenter[i]) < 0) {
            known.push(inControlCenter[i]);
        }
        var at = extra.indexOf(inControlCenter[i]);
        if (at >= 0) {
            extra.splice(at, 1);
        }
    }
    tray.writeConfig("knownItems", known);
    tray.writeConfig("extraItems", extra);
}

// "Tue 8 Dec  23:36", like the menu bar clock on a Mac.
function tahoeClock(clock) {
    setConfig(clock, ["Appearance"], "showDate", true);
    setConfig(clock, ["Appearance"], "dateFormat", "custom");
    setConfig(clock, ["Appearance"], "customDateFormat", "ddd d MMM");
    setConfig(clock, ["Appearance"], "dateDisplayFormat", 1);   // beside the time
}

// ---- wallpaper on every screen
var all = desktops();
for (var i = 0; i < all.length; ++i) {
    var d = all[i];
    d.wallpaperPlugin = "org.kde.image";
    d.currentConfigGroup = ["Wallpaper", "org.kde.image", "General"];
    d.writeConfig("Image", "file:///usr/share/wallpapers/FendarOS/");
}

// ---- top bar
var top = new Panel;
top.location = "top";
top.height = Math.max(26, 2 * Math.floor(gridUnit * 1.4 / 2));

// FendarOS Start (start menu); Plasma's Kickoff if it is missing.
var menu = safeAdd(top, "org.fendaros.launcher") || safeAdd(top, "org.kde.plasma.kickoff");
setConfig(menu, ["General"], "icon", logo);
setConfig(menu, ["Shortcuts"], "global", "Alt+F1");
safeAdd(top, "org.kde.plasma.appmenu");
safeAdd(top, "org.kde.plasma.panelspacer");
// Right side, as in macOS Tahoe: app icons, Wi-Fi and notifications (the tray),
// battery, Search, Control Center, then the date and time.
tidyTray(safeAdd(top, "org.kde.plasma.systemtray"));
safeAdd(top, "org.fendaros.battery");
safeAdd(top, "org.fendaros.search");
safeAdd(top, "org.fendaros.controlcenter");
tahoeClock(safeAdd(top, "org.kde.plasma.digitalclock"));

// ---- floating dock
var dock = new Panel;
dock.location = "bottom";
dock.height = Math.max(56, 2 * Math.floor(gridUnit * 3.4 / 2));
dock.lengthMode = "fit";
dock.alignment = "center";
dock.hiding = "dodgewindows";
try { dock.floating = true; } catch (e) { }

// Full-screen grid of all apps (FendarOS Start in "launchpad" mode); Plasma's
// Application Dashboard if FendarOS Start is missing.
var start = safeAdd(dock, "org.fendaros.launcher");
if (start) {
    setConfig(start, ["General"], "launchpad", true);
} else {
    start = safeAdd(dock, "org.kde.plasma.kickerdash");
    // The Application Dashboard takes a custom button image, not "icon".
    setConfig(start, ["General"], "useCustomButtonImage", true);
    setConfig(start, ["General"], "customButtonImage", "/usr/share/icons/hicolor/scalable/apps/fendaros-apps.svg");
}
setConfig(start, ["General"], "icon", appsIcon);
setConfig(start, ["Shortcuts"], "global", "Meta+A");

var launchers = [
    "applications:org.kde.dolphin.desktop",
    "applications:firefox-esr.desktop",
    "applications:org.kde.konsole.desktop",
    "applications:org.kde.discover.desktop",
    "applications:systemsettings.desktop"
];
if (hasApp("virt-manager.desktop")) {
    launchers.push("applications:virt-manager.desktop");
}
// Live ISO only: the installer sits in the dock.
if (hasApp("calamares-install-debian.desktop")) {
    launchers.unshift("applications:calamares-install-debian.desktop");
}

var tasks = safeAdd(dock, "org.kde.plasma.icontasks");
setConfig(tasks, ["General"], "launchers", launchers);
setConfig(tasks, ["General"], "showOnlyCurrentDesktop", false);
setConfig(tasks, ["General"], "iconSpacing", 2);
safeAdd(dock, "org.kde.plasma.marginsseparator");
safeAdd(dock, "org.kde.plasma.trash");
