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
const known = new Set(["org.kde.plasma.kickoff", "org.kde.plasma.kickerdash", "org.kde.plasma.appmenu",
    "org.kde.plasma.panelspacer", "org.kde.plasma.systemtray", "org.kde.plasma.digitalclock",
    "org.kde.plasma.icontasks", "org.kde.plasma.marginsseparator", "org.kde.plasma.trash"]);

class Widget {
    constructor(type) { this.type = type; this.config = {}; this.currentConfigGroup = []; }
    writeConfig(k, v) { this.config[this.currentConfigGroup.join("/") + "/" + k] = v; }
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
for (const t of ["org.kde.plasma.kickoff", "org.kde.plasma.systemtray", "org.kde.plasma.digitalclock"])
    if (!types(top).includes(t)) fail("top bar is missing " + t);
for (const t of ["org.kde.plasma.kickerdash", "org.kde.plasma.icontasks"])
    if (!types(dock).includes(t)) fail("dock is missing " + t);
const dash = dock.widgets.find((w) => w.type === "org.kde.plasma.kickerdash");
if (dash.config["General/useCustomButtonImage"] !== true || !String(dash.config["General/customButtonImage"]).endsWith(".svg"))
    fail("dock launcher must use the FendarOS logo as its custom button image");
const menu = top.widgets.find((w) => w.type === "org.kde.plasma.kickoff");
if (!String(menu.config["General/icon"]).endsWith(".svg")) fail("top-bar menu must use the FendarOS logo");
const tasks = dock.widgets.find((w) => w.type === "org.kde.plasma.icontasks");
const launchers = tasks.config["General/launchers"];
if (!Array.isArray(launchers) || launchers.length < 5) fail("dock launchers missing");
if (live !== launchers.includes("applications:calamares-install-debian.desktop")) fail("installer launcher wrong for live=" + live);
if (desktop.wallpaperPlugin !== "org.kde.image") fail("wallpaper plugin not set");
if (!String(desktop.config["Wallpaper/org.kde.image/General/Image"]).includes("FendarOS")) fail("wallpaper not FendarOS");
console.log("layout OK (" + (live ? "live" : "installed") + "): top=" + types(top).length + " widgets, dock=" +
    types(dock).length + " widgets, launchers: " + launchers.join(", "));
