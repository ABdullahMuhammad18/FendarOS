// Runs the one-time Plasma update script for earlier FendarOS top bars against a
// mock of Plasma's scripting API: an old top bar must get battery, Search and
// Control Center before the clock, and new or foreign top bars must be left alone.
// Usage: node tests/topbar-update-test.js
"use strict";
const fs = require("fs");
const path = require("path");
const vm = require("vm");

const file = path.join(__dirname, "..", "fendaros", "files", "usr", "share", "plasma", "shells",
    "org.kde.plasma.desktop", "contents", "updates", "fendaros-tahoe-topbar.js");

function run(panelSpecs, prepare) {
    const trays = new Map();
    class Widget {
        constructor(panel, type) {
            this.panel = panel; this.type = type; this.config = {}; this.currentConfigGroup = [];
            if (type === "org.kde.plasma.systemtray") {
                const inner = new Widget(null, "org.kde.plasma.private.systemtray");
                inner.id = 200 + trays.size;
                inner.config["General/knownItems"] = "org.kde.plasma.volume,org.kde.plasma.battery,org.kde.plasma.networkmanagement";
                inner.config["General/extraItems"] = "org.kde.plasma.volume,org.kde.plasma.battery,org.kde.plasma.networkmanagement";
                trays.set(inner.id, inner);
                this.config["/SystrayContainmentId"] = inner.id;
            }
        }
        writeConfig(k, v) { this.config[this.currentConfigGroup.join("/") + "/" + k] = v; }
        readConfig(k) { return this.config[this.currentConfigGroup.join("/") + "/" + k]; }
        remove() { this.panel.list.splice(this.panel.list.indexOf(this), 1); }
    }
    class Panel {
        constructor(location, types) { this.location = location; this.list = []; for (const t of types) this.addWidget(t); }
        addWidget(t) { const w = new Widget(this, t); this.list.push(w); return w; }
        widgets(type) { return this.list.filter((w) => !type || w.type === type); }
    }
    const ps = panelSpecs.map(([loc, types]) => new Panel(loc, types));
    if (prepare) prepare(ps);
    const sandbox = { panels: () => ps, desktopById: (id) => trays.get(id) || null, print: (m) => console.log("  plasma print: " + m) };
    vm.createContext(sandbox);
    vm.runInContext(fs.readFileSync(file, "utf8"), sandbox, { filename: file });
    return { ps, trays };
}
function fail(msg) { console.error("FAIL: " + msg); process.exit(1); }
const types = (p) => p.list.map((w) => w.type);

// An earlier FendarOS top bar.
const old = ["org.fendaros.launcher", "org.kde.plasma.appmenu", "org.kde.plasma.panelspacer",
             "org.kde.plasma.systemtray", "org.kde.plasma.digitalclock"];
let r = run([["top", old], ["bottom", ["org.fendaros.launcher", "org.kde.plasma.icontasks"]]], (ps) => {
    ps[0].list[0].config["General/icon"] = "/usr/share/fendaros/logo.svg";
    ps[1].list[0].config["General/icon"] = "/usr/share/fendaros/logo.svg";
    ps[1].list[0].config["General/launchpad"] = "true";
});
if (r.ps[0].list[0].config["General/icon"] !== "/usr/share/fendaros/mark-symbolic.svg") fail("top-left button should get the one-colour mark");
if (r.ps[1].list[0].config["General/icon"] !== "fendaros-apps") fail("dock all-apps button should get its own icon");
const want = old.slice(0, 4).concat(["org.fendaros.battery", "org.fendaros.search", "org.fendaros.controlcenter", "org.kde.plasma.digitalclock"]);
if (JSON.stringify(types(r.ps[0])) !== JSON.stringify(want)) fail("old top bar became " + types(r.ps[0]).join(", "));
if (JSON.stringify(types(r.ps[1])) !== JSON.stringify(["org.fendaros.launcher", "org.kde.plasma.icontasks"])) fail("dock must not change");
const clock = r.ps[0].list[r.ps[0].list.length - 1];
if (clock.config["Appearance/customDateFormat"] !== "ddd d MMM") fail("clock not set to Tahoe style");
const tray = [...r.trays.values()][0];
if (tray.config["General/extraItems"].join(",") !== "org.kde.plasma.networkmanagement") fail("tray should keep only Wi-Fi here, got " + tray.config["General/extraItems"]);
if (!tray.config["General/knownItems"].includes("org.kde.plasma.bluetooth")) fail("Bluetooth must be known (kept off)");

// Already up to date, or not a FendarOS top bar: unchanged.
const current = want.slice();
r = run([["top", current]]);
if (JSON.stringify(types(r.ps[0])) !== JSON.stringify(current)) fail("current top bar must not change");
const foreign = ["org.kde.plasma.kickoff", "org.kde.plasma.systemtray", "org.kde.plasma.digitalclock"];
r = run([["top", foreign]]);
if (JSON.stringify(types(r.ps[0])) !== JSON.stringify(foreign)) fail("a non-FendarOS top bar must not change");
console.log("top bar update OK: " + want.join(", "));
