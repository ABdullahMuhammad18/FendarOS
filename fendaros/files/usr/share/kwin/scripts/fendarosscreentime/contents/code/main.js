// FendarOS Screen Time: tell the Screen Time service (fendaros-screentimed,
// started by D-Bus on first use) which app is in front. Nothing leaves the PC.
function report(w) {
    var id = "";
    var title = "";
    if (w) {
        id = w.desktopFileName || w.resourceClass || "";
        title = w.caption || "";
    }
    callDBus("org.fendaros.ScreenTime", "/org/fendaros/ScreenTime", "org.fendaros.ScreenTime",
             "Activated", String(id), String(title));
}
workspace.windowActivated.connect(report);
report(workspace.activeWindow);
