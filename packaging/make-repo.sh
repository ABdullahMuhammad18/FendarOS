#!/bin/bash
# Lay out and sign the FendarOS update source (served from the "apt" branch).
#
#   packaging/make-repo.sh SITE DEB...
#
# Writes SITE/pool and SITE/dists/stable (Packages, Release, InRelease,
# Release.gpg), signed with the key in $GNUPGHOME (see signing-key.sh), plus
# SITE/join.sh for systems installed before the update source existed.
set -Eeuo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
SITE="${1:?site directory needed}"
shift
(($#)) || { echo "no packages given" >&2; exit 1; }
rm -rf "$SITE/dists" "$SITE/pool"
mkdir -p "$SITE/pool/main/f/fendaros"
cp "$@" "$SITE/pool/main/f/fendaros/"
cd "$SITE"
for arch in amd64 all; do
    d="dists/stable/main/binary-$arch"
    mkdir -p "$d"
    apt-ftparchive packages pool > "$d/Packages"
    gzip -9kn "$d/Packages"
done
apt-ftparchive \
    -o APT::FTPArchive::Release::Origin=FendarOS \
    -o APT::FTPArchive::Release::Label=FendarOS \
    -o APT::FTPArchive::Release::Suite=stable \
    -o APT::FTPArchive::Release::Codename=stable \
    -o APT::FTPArchive::Release::Architectures="amd64 all" \
    -o APT::FTPArchive::Release::Components=main \
    -o APT::FTPArchive::Release::Description="FendarOS updates" \
    release dists/stable > dists/stable/Release.new
mv dists/stable/Release.new dists/stable/Release
gpg --batch --yes --clearsign -o dists/stable/InRelease dists/stable/Release
gpg --batch --yes --armor --detach-sign -o dists/stable/Release.gpg dists/stable/Release
cp "$HERE/join.sh" join.sh
cp "$HERE/fendaros.sources" fendaros.sources
cat > README.md <<'MD'
# FendarOS update source

Signed Debian package source for FendarOS's own parts. FendarOS systems use it
automatically. Systems installed before it existed can join with:

    curl -fsSL https://raw.githubusercontent.com/ABdullahMuhammad18/FendarOS/apt/join.sh | sudo bash
MD
echo "update source ready: $(cat dists/stable/main/binary-amd64/Packages | grep -c '^Package:') package(s)"
