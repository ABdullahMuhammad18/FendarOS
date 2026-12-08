// Runs the FendarOS Plasma layout script against a mock of Plasma's scripting API
// and checks the result: two panels, the expected widgets, launchers and wallpaper.
// Usage: node tests/layout-test.js [--live]
"use strict";
const fs = require("fs");
const path = require("path");
const vm = require("vm");

const file = path.join(__dirname, "..", "fendaros", "files", "usr", "share", "plasma",
    "look-and-feel", "org.fendaros.desktop", "contents", "layouts", "org.kde.plasma.desktop-layout.js");
const live = process.argv.includes("--live");

// Widgets that exist in Plasma 6 (plasma-desktop / plasma-workspace).
const fallback = process.argv.includes("--no-fendaros-start");
const known = new Set(["org.kde.plasma.kickoff", "org.kde.plasma.kickerdash", "org.kde.plasma.appmenu",
    "org.kde.plasma.panelspacer", "org.kde.plasma.systemtray", "org.kde.plasma.digitalclock",
    "org.kde.plasma.icontasks", "org.kde.plasma.marginsseparator", "org.kde.plasma.trash"]);
if (!fallback) {
    for (const id of ["org.fendaros.launcher", "org.fendaros.battery", "org.fendaros.search", "org.fendaros.controlcenter"])
        known.add(id);
}

// The system tray keeps its own settings in a separate containment.
const trays = new Map();
class Widget {
    constructor(type) {
        this.type = type; this.config = {}; this.currentConfigGroup = [];
        if (type === "org.kde.plasma.systemtray") {
            const inner = new Widget("org.kde.plasma.private.systemtray");
            inner.id = 100 + trays.size;
            // What a tray that has already started knows about.
            inner.config["General/knownItems"] = ["org.kde.plasma.volume", "org.kde.plasma.networkmanagement"];
            inner.config["General/extraItems"] = ["org.kde.plasma.volume", "org.kde.plasma.networkmanagement"];
            trays.set(inner.id, inner);
            this.config["/SystrayContainmentId"] = inner.id;
        }
    }
    writeConfig(k, v) { this.config[this.currentConfigGroup.join("/") + "/" + k] = v; }
    readConfig(k) { return this.config[this.currentConfigGroup.join("/") + "/" + k]; }
}
const panels = [];
class Panel {
    constructor() {
        this.widgets = []; this.location = "floating"; this.height = 0;
        this.lengthMode = "fill"; this.alignment = "left"; this.hiding = "none";
        panels.push(this);
        Object.seal(this); // like a real QObject: unknown properties cannot be added
    }
    addWidget(t) {
        if (!known.has(t)) return null;
        const w = new Widget(t); this.widgets.push(w); return w;
    }
}
const desktop = new Widget("org.kde.plasma.folder");
desktop.wallpaperPlugin = "";
const apps = new Set(["virt-manager.desktop"].concat(live ? ["calamares-install-debian.desktop"] : []));

const sandbox = {
    Panel, gridUnit: 18, print: (m) => console.log("  plasma print: " + m),
    desktops: () => [desktop],
    applicationExists: (n) => apps.has(n),
    desktopById: (id) => trays.get(id) || null,
    Math,
};
vm.createContext(sandbox);
vm.runInContext(fs.readFileSync(file, "utf8"), sandbox, { filename: file });

function fail(msg) { console.error("FAIL: " + msg); process.exit(1); }
if (panels.length !== 2) fail("expected 2 panels, got " + panels.length);
const [top, dock] = panels;
if (top.location !== "top") fail("first panel should be at the top");
if (dock.location !== "bottom" || dock.lengthMode !== "fit" || dock.alignment !== "center") fail("dock should be bottom/fit/center");
const types = (p) => p.widgets.map((w) => w.type);
const startId = fallback ? "org.kde.plasma.kickoff" : "org.fendaros.launcher";
const gridId = fallback ? "org.kde.plasma.kickerdash" : "org.fendaros.launcher";
for (const t of [startId, "org.kde.plasma.systemtray", "org.kde.plasma.digitalclock"])
    if (!types(top).includes(t)) fail("top bar is missing " + t);
for (const t of [gridId, "org.kde.plasma.icontasks"])
    if (!types(dock).includes(t)) fail("dock is missing " + t);
const dash = dock.widgets.find((w) => w.type === gridId);
if (fallback) {
    if (dash.config["General/useCustomButtonImage"] !== true || !String(dash.config["General/customButtonImage"]).endsWith(".svg"))
        fail("dock launcher must use the FendarOS logo as its custom button image");
} else {
    if (dash.config["General/launchpad"] !== true) fail("dock launcher must open the full-screen app grid");
    if (dash.config["General/icon"] !== "fendaros-apps") fail("dock all-apps button must use the all-apps icon, not the logo");
}
if (dash.config["Shortcuts/global"] !== "Meta+A") fail("dock launcher must have Meta+A");
const menu = top.widgets.find((w) => w.type === startId);
if (!String(menu.config["General/icon"]).endsWith("mark-symbolic.svg")) fail("top-bar menu must use the one-colour FendarOS mark");
if (!fallback && menu.config["General/launchpad"] === true) fail("top-bar menu must be the start menu, not the app grid");
if (!fallback) {
    // Tahoe right side: tray, battery, Search, Control Center, clock.
    const right = types(top).slice(types(top).indexOf("org.kde.plasma.systemtray"));
    const want = ["org.kde.plasma.systemtray", "org.fendaros.battery", "org.fendaros.search",
                  "org.fendaros.controlcenter", "org.kde.plasma.digitalclock"];
    if (JSON.stringify(right) !== JSON.stringify(want)) fail("top bar right side should be " + want.join(", ") + ", got " + right.join(", "));
}
const clock = top.widgets.find((w) => w.type === "org.kde.plasma.digitalclock");
if (clock.config["Appearance/dateFormat"] !== "custom" || clock.config["Appearance/customDateFormat"] !== "ddd d MMM"
    || clock.config["Appearance/dateDisplayFormat"] !== 1) fail("clock should read like \"Tue 8 Dec 23:36\"");
const tray = [...trays.values()][0];
for (const id of ["org.kde.plasma.volume", "org.kde.plasma.bluetooth", "org.kde.plasma.battery", "org.kde.plasma.brightness", "org.kde.plasma.mediacontroller"]) {
    if (!tray.config["General/knownItems"].includes(id)) fail("tray must know " + id + " (so it stays off)");
    if (tray.config["General/extraItems"].includes(id)) fail("tray must not show " + id);
}
if (!tray.config["General/extraItems"].includes("org.kde.plasma.networkmanagement")) fail("tray must keep Wi-Fi");
const tasks = dock.widgets.find((w) => w.type === "org.kde.plasma.icontasks");
const launchers = tasks.config["General/launchers"];
if (!Array.isArray(launchers) || launchers.length < 5) fail("dock launchers missing");
if (live !== launchers.includes("applications:calamares-install-debian.desktop")) fail("installer launcher wrong for live=" + live);
if (desktop.wallpaperPlugin !== "org.kde.image") fail("wallpaper plugin not set");
if (!String(desktop.config["Wallpaper/org.kde.image/General/Image"]).includes("FendarOS")) fail("wallpaper not FendarOS");
console.log("layout OK (" + (live ? "live" : "installed") + (fallback ? ", Plasma launchers" : "") + "): top=" + types(top).length + " widgets, dock=" +
    types(dock).length + " widgets, launchers: " + launchers.join(", "));
