// FendarOS: give top bars set up by an earlier FendarOS the macOS Tahoe right
// side (battery, Search, Control Center, "Tue 8 Dec 23:36" clock) and move
// sound, Bluetooth, brightness, battery and media out of the tray.
// Plasma runs this once per account. New accounts already have it all from the
// FendarOS layout, and are left alone.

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
    trayWidget.currentConfigGroup = [];
    var id = trayWidget.readConfig("SystrayContainmentId");
    var tray = id ? desktopById(id) : null;
    if (!tray) {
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

function add(panel, plugin) {
    try {
        return panel.addWidget(plugin);
    } catch (e) {
        print("FendarOS: could not add " + plugin + ": " + e);
        return null;
    }
}

var all = panels();

// The FendarOS logo stays only at the top left, in one colour; the dock's
// all-apps button gets its own icon.
for (var a = 0; a < all.length; ++a) {
    var launchers = all[a].widgets("org.fendaros.launcher");
    for (var b = 0; b < launchers.length; ++b) {
        var w = launchers[b];
        w.currentConfigGroup = ["General"];
        var icon = String(w.readConfig("icon") || "");
        if (icon === "" || icon === "/usr/share/fendaros/logo.svg") {
            var grid = String(w.readConfig("launchpad")) === "true";
            w.writeConfig("icon", grid ? "fendaros-apps" : "/usr/share/fendaros/mark-symbolic.svg");
        }
    }
}

for (var i = 0; i < all.length; ++i) {
    var p = all[i];
    if (p.location !== "top") {
        continue;
    }
    var ws = p.widgets();
    var isFendarOS = false, done = false, tray = null, clocks = [];
    for (var j = 0; j < ws.length; ++j) {
        var t = ws[j].type;
        if (t === "org.fendaros.launcher") isFendarOS = true;
        if (t === "org.fendaros.controlcenter") done = true;
        if (t === "org.kde.plasma.systemtray") tray = ws[j];
        if (t === "org.kde.plasma.digitalclock") clocks.push(ws[j]);
    }
    if (!isFendarOS || done) {
        continue;
    }
    if (tray) {
        tidyTray(tray);
    }
    // The clock goes back at the far right, after the new buttons.
    for (var k = 0; k < clocks.length; ++k) {
        clocks[k].remove();
    }
    add(p, "org.fendaros.battery");
    add(p, "org.fendaros.search");
    add(p, "org.fendaros.controlcenter");
    var clock = add(p, "org.kde.plasma.digitalclock");
    if (clock) {
        clock.currentConfigGroup = ["Appearance"];
        clock.writeConfig("showDate", true);
        clock.writeConfig("dateFormat", "custom");
        clock.writeConfig("customDateFormat", "ddd d MMM");
        clock.writeConfig("dateDisplayFormat", 1);
    }
}
