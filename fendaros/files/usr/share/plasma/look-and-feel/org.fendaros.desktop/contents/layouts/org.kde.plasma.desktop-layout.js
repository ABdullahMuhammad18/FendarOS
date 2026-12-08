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

var logo = "/usr/share/fendaros/logo.svg";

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
safeAdd(top, "org.kde.plasma.systemtray");
var clock = safeAdd(top, "org.kde.plasma.digitalclock");
setConfig(clock, ["Appearance"], "showDate", true);
setConfig(clock, ["Appearance"], "dateFormat", "shortDate");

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
    setConfig(start, ["General"], "customButtonImage", logo);
}
setConfig(start, ["General"], "icon", logo);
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
