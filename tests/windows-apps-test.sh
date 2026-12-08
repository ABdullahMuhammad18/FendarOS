#!/bin/bash
# Does FendarOS really run Windows programs? Builds three small Windows programs
# (a 64-bit and a 32-bit console program, and a 64-bit program with a window)
# and runs them with Wine as a normal user, on a virtual screen.
# Run as root after fendaros/setup.sh:   tests/windows-apps-test.sh [USER]
set -Eeuo pipefail
U="${1:-tester}"
HOMEDIR="$(getent passwd "$U" | cut -d: -f6)"

DEBIAN_FRONTEND=noninteractive apt-get install -y -qq --no-install-recommends \
    gcc-mingw-w64-x86-64 gcc-mingw-w64-i686 xvfb xauth >/dev/null

T="$(mktemp -d)"
chmod 755 "$T"
cat > "$T/hello.c" <<'C'
#include <windows.h>
#include <stdio.h>
int main(void) {
    char dir[MAX_PATH];
    GetWindowsDirectoryA(dir, sizeof dir);
    printf("Windows program OK: %d-bit, Windows folder %s\n", (int)(sizeof(void *) * 8), dir);
    return 0;
}
C
cat > "$T/window.c" <<'C'
#include <windows.h>
static LRESULT CALLBACK proc(HWND w, UINT m, WPARAM a, LPARAM b) {
    if (m == WM_TIMER) { DestroyWindow(w); return 0; }
    if (m == WM_DESTROY) { PostQuitMessage(42); return 0; }
    return DefWindowProcA(w, m, a, b);
}
int WINAPI WinMain(HINSTANCE i, HINSTANCE p, LPSTR c, int s) {
    WNDCLASSA wc = {0};
    wc.lpfnWndProc = proc; wc.hInstance = i; wc.lpszClassName = "FendarOSTest";
    RegisterClassA(&wc);
    HWND w = CreateWindowA("FendarOSTest", "FendarOS Windows app test", WS_OVERLAPPEDWINDOW | WS_VISIBLE,
                           100, 100, 480, 320, NULL, NULL, i, NULL);
    if (!w) return 1;
    SetTimer(w, 1, 1500, NULL);
    MSG msg;
    while (GetMessageA(&msg, NULL, 0, 0) > 0) { TranslateMessage(&msg); DispatchMessageA(&msg); }
    return (int)msg.wParam;   /* 42 when the window opened and closed normally */
}
C
x86_64-w64-mingw32-gcc -O2 -o "$T/hello64.exe" "$T/hello.c"
i686-w64-mingw32-gcc -O2 -o "$T/hello32.exe" "$T/hello.c"
x86_64-w64-mingw32-gcc -O2 -mwindows -o "$T/window64.exe" "$T/window.c"
chmod 644 "$T"/*.exe

echo "Wine: $(wine --version 2>/dev/null || echo missing)"
# mscoree/mshtml off: skip the .NET and web-engine installers on this first run.
out="$(runuser -u "$U" -- env -i HOME="$HOMEDIR" USER="$U" PATH=/usr/bin:/bin WINEDEBUG=-all \
    WINEDLLOVERRIDES="mscoree,mshtml=" xvfb-run -a bash -c "
        wineboot -i >/dev/null 2>&1
        wine '$T/hello64.exe'
        wine '$T/hello32.exe'
        wine '$T/window64.exe'; echo \"window exit code: \$?\"
        wine cmd /c ver
        wineserver -k
    " 2>&1 | tr -d '\r')"
echo "$out"

fail=0
grep -q "Windows program OK: 64-bit" <<<"$out" || { echo "✗ 64-bit Windows program did not run"; fail=1; }
grep -q "Windows program OK: 32-bit" <<<"$out" || { echo "✗ 32-bit Windows program did not run"; fail=1; }
grep -q "window exit code: 42" <<<"$out" || { echo "✗ program with a window did not run"; fail=1; }
grep -qi "Microsoft Windows" <<<"$out" || { echo "✗ Windows command prompt did not run"; fail=1; }
assoc="$(runuser -u "$U" -- env HOME="$HOMEDIR" xdg-mime query default application/x-ms-dos-executable 2>/dev/null || true)"
echo ".exe files open with: ${assoc:-nothing}"
[[ -n "$assoc" ]] || { echo "✗ .exe files are not linked to Wine"; fail=1; }
rm -rf "$T"
if [[ $fail -eq 0 ]]; then echo "✓ Windows apps run: 64-bit, 32-bit, windows, command prompt"; fi
exit "$fail"
