#!/usr/bin/env python3
"""Render a QML file offscreen and save a screenshot; fail on any QML warning.

Usage: render_qml.py FILE.qml OUT.png WIDTH HEIGHT [prop=value ...] [--wait MS] [--import DIR]
       [--allow TEXT]   (a warning containing TEXT is expected, e.g. an optional picture)
Needs PySide6 (pip install PySide6).
"""
import os
import sys

os.environ.setdefault("QT_QPA_PLATFORM", "offscreen")
os.environ.setdefault("QT_QUICK_BACKEND", "software")

from PySide6.QtCore import QTimer, QUrl, qInstallMessageHandler, QtMsgType  # noqa: E402
from PySide6.QtGui import QGuiApplication  # noqa: E402
from PySide6.QtQuick import QQuickView  # noqa: E402

problems = []
allowed = []


def handler(mode, ctx, msg):
    if any(a in msg for a in allowed):
        print(f"[qt, expected] {msg}", file=sys.stderr)
        return
    # Only problems in the QML itself count (they always name the file);
    # platform chatter from the headless test machine does not.
    if mode in (QtMsgType.QtWarningMsg, QtMsgType.QtCriticalMsg, QtMsgType.QtFatalMsg) and (
            "file:" in msg or ".qml" in msg or "Error" in msg):
        problems.append(msg)
    print(f"[qt] {msg}", file=sys.stderr)


def main():
    args = sys.argv[1:]
    wait = 1500
    imports = []
    while "--allow" in args:
        i = args.index("--allow")
        allowed.append(args[i + 1])
        del args[i:i + 2]
    while "--import" in args:
        i = args.index("--import")
        imports.append(args[i + 1])
        del args[i:i + 2]
    if "--wait" in args:
        i = args.index("--wait")
        wait = int(args[i + 1])
        del args[i:i + 2]
    qml, outpng, w, h, *props = args
    qInstallMessageHandler(handler)
    app = QGuiApplication(sys.argv[:1])
    view = QQuickView()
    view.setResizeMode(QQuickView.SizeRootObjectToView)
    view.resize(int(w), int(h))
    for p in imports:
        view.engine().addImportPath(os.path.abspath(p))
    view.setSource(QUrl.fromLocalFile(os.path.abspath(qml)))
    if view.status() != QQuickView.Ready:
        for e in view.errors():
            problems.append(e.toString())
        print("\n".join(problems), file=sys.stderr)
        sys.exit(1)
    root = view.rootObject()
    for p in props:
        k, v = p.split("=", 1)
        root.setProperty(k, int(v) if v.lstrip("-").isdigit() else v)
    view.show()

    def grab():
        img = view.grabWindow()
        img.save(outpng)
        app.quit()

    QTimer.singleShot(wait, grab)
    app.exec()
    if problems:
        print("QML problems:\n  " + "\n  ".join(problems), file=sys.stderr)
        sys.exit(1)
    print(f"rendered {qml} -> {outpng}")


if __name__ == "__main__":
    main()
