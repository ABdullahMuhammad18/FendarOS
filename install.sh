#!/usr/bin/env bash
# Turn this Debian 13 installation into FendarOS.
#   ./install.sh            (asks for your password)
#   ./install.sh --help     options: --light, --no-face, --no-windows, --no-vm
set -Eeuo pipefail
HERE="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
SETUP="$HERE/fendaros/setup.sh"
ME="$(id -un)"

if [[ $EUID -eq 0 ]]; then
    exec bash "$SETUP" "$@"
elif id -nG "$ME" | tr ' ' '\n' | grep -qx sudo; then
    exec sudo bash "$SETUP" --user "$ME" "$@"
else
    echo "Your account can't use sudo, so enter the root password set during Debian's installation:"
    args="$(printf '%q ' "$@")"
    exec su -c "bash '$SETUP' --user '$ME' $args" root
fi
