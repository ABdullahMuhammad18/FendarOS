// FendarOS power screen helper (see /usr/local/bin/fendaros-power-screen).
//  - The sign-out / shutdown / restart screen: kept on top, full screen and
//    active, so nothing else can be clicked while apps close; its small
//    "Waiting for …" bar goes to the top of the screen.
//  - Any other window that opens (usually an app asking to save its work) is
//    reported to the screen, which then steps aside and says which app it is.
//    When the screen is not up, the call just finds nobody (no cost).
const SELF = "fendaros-power-screen";

function isSelf(w) {
    return String(w.resourceClass) === SELF || String(w.resourceName) === SELF;
}

workspace.windowAdded.connect(function (w) {
    if (!w) {
        return;
    }
    if (isSelf(w)) {
        w.keepAbove = true;
        w.skipTaskbar = true;
        w.skipSwitcher = true;
        if (String(w.caption).indexOf("(waiting)") >= 0) {
            const area = workspace.clientArea(KWin.PlacementArea, w);
            const g = w.frameGeometry;
            w.frameGeometry = { x: Math.round(area.x + (area.width - g.width) / 2), y: area.y + 12, width: g.width, height: g.height };
        } else {
            w.fullScreen = true;
            workspace.activeWindow = w;
        }
        return;
    }
    if (!(w.normalWindow || w.dialog)) {
        return;
    }
    callDBus("org.fendaros.PowerScreen", "/org/fendaros/PowerScreen", "org.fendaros.PowerScreen",
             "WindowAppeared", String(w.resourceClass), String(w.caption));
});
