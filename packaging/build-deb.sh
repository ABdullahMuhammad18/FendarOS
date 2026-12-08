#!/bin/bash
# Build the "fendaros" package: FendarOS's own parts (look, tools, settings) as
# one Debian package, so FendarOS updates arrive like any other update
# (App Store > Updates, or apt).
#
#   packaging/build-deb.sh BUILD [KEYRING] [OUTDIR]
#     BUILD     build number (the package version is <VERSION>.<BUILD>, e.g. 1.0.24)
#     KEYRING   FendarOS's public signing key (binary); with it, the package also
#               adds the signed FendarOS update source. Without it, no source.
#     OUTDIR    where the .deb goes (default: output)
#
# The package holds a copy of fendaros/ in /usr/lib/fendaros; after an update,
# its postinst runs "setup.sh --update", which re-applies FendarOS's files and
# settings (no downloads). New Debian packages come in as dependencies.
set -Eeuo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD="${1:?build number needed}"
KEYRING="${2:-}"
OUT="${3:-$ROOT/output}"
VERSION="$(tr -d '[:space:]' < "$ROOT/VERSION").$BUILD"
STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT

mkdir -p "$STAGE/DEBIAN" "$STAGE/usr/lib/fendaros" "$OUT"
cp -a "$ROOT/fendaros/." "$STAGE/usr/lib/fendaros/"
echo "$BUILD" > "$STAGE/usr/lib/fendaros/BUILD"
chmod -R u+rwX,go+rX,go-w "$STAGE/usr"

if [[ -n "$KEYRING" ]]; then
    install -D -m 644 "$KEYRING" "$STAGE/usr/share/keyrings/fendaros-archive-keyring.gpg"
    # The source itself goes into /etc/apt on a running system (postinst, or at
    # start-up by fendaros-updates-source.service), never inside an image build,
    # where apt must not depend on it.
    install -D -m 644 "$ROOT/packaging/fendaros.sources" "$STAGE/usr/share/fendaros/apt/fendaros.sources"
fi

# Depends: what FendarOS cannot work without (lines marked ! in the lists the
# package keeps up to date); Recommends: the rest.
lists=(desktop security apps)
deps=()
recs=()
for l in "${lists[@]}"; do
    f="$ROOT/fendaros/packages/$l.list"
    [[ -f "$f" ]] || continue
    while IFS= read -r line || [[ -n "$line" ]]; do
        line="${line%%#*}"; line="${line//[[:space:]]/}"
        [[ -z "$line" || "$line" == *:* ]] && continue
        if [[ "$line" == !* ]]; then deps+=("${line#!}"); else recs+=("$line"); fi
    done < "$f"
done
join() { local IFS=,; local s="$*"; echo "${s//,/, }"; }

cat > "$STAGE/DEBIAN/control" <<CTRL
Package: fendaros
Version: $VERSION
Architecture: all
Maintainer: FendarOS <updates@fendaro.online>
Section: misc
Priority: optional
Homepage: https://github.com/ABdullahMuhammad18/FendarOS
Depends: bash, coreutils, $(join "${deps[@]}")
Recommends: $(join "${recs[@]}")
Description: FendarOS: look, tools and settings
 FendarOS's own parts on top of Debian 13 and KDE Plasma: the glass look,
 top bar, Control Center, Start menu, lock and login screens, boot screen,
 face unlock and Windows-app helpers, and FendarOS's settings. Updating this
 package updates FendarOS.
CTRL

cat > "$STAGE/DEBIAN/postinst" <<'POST'
#!/bin/sh
# Re-apply FendarOS's files and settings after an update. Not inside an image
# build (no running system there; the build applies everything itself).
set -e
[ "$1" = configure ] || exit 0
if [ -d /run/systemd/system ] || [ "${FENDAROS_FORCE_UPDATE:-}" = 1 ]; then
    if [ -f /usr/share/fendaros/apt/fendaros.sources ]; then
        install -m 644 /usr/share/fendaros/apt/fendaros.sources /etc/apt/sources.list.d/fendaros.sources
    fi
    bash /usr/lib/fendaros/setup.sh --update || echo "FendarOS: some settings could not be re-applied; see /var/log/fendaros-setup.log" >&2
fi
exit 0
POST
chmod 755 "$STAGE/DEBIAN/postinst"

dpkg-deb --root-owner-group -Zxz --build "$STAGE" "$OUT/fendaros_${VERSION}_all.deb" >/dev/null
echo "$OUT/fendaros_${VERSION}_all.deb"
