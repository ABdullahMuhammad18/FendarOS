// FendarOS: show on-screen displays (volume, brightness, keyboard light, mic...)
// low on the screen, just above the dock, instead of KWin's two-thirds height.

function place(w) {
    var area = workspace.clientArea(KWin.FullScreenArea, w);
    var g = w.frameGeometry;
    if (g.width <= 0 || g.height <= 0) {
        return;
    }
    // Keep clear of the dock: about an eighth of the screen from the bottom edge.
    var gap = Math.max(96, Math.round(area.height * 0.125));
    var x = Math.round(area.x + (area.width - g.width) / 2);
    var y = Math.round(area.y + area.height - gap - g.height);
    if (Math.abs(g.x - x) < 1 && Math.abs(g.y - y) < 1) {
        return;
    }
    w.frameGeometry = { x: x, y: y, width: g.width, height: g.height };
}

workspace.windowAdded.connect(function (w) {
    if (!w.onScreenDisplay) {
        return;
    }
    place(w);
    // The pop-up can change size while it is shown (other text); stay centred.
    w.frameGeometryChanged.connect(function () { place(w); });
});
