#!/bin/bash
# A second, flat copy of the update source, served as the assets of the
# "updates" release: GitHub hands release files out fresh, while the "apt"
# branch can be served stale by its cache for a while after an update.
#
#   packaging/make-flat.sh OUT DEB...
#
# Writes OUT/ with the packages, Packages(.gz), Release, InRelease and
# Release.gpg, signed with the key in $GNUPGHOME (see signing-key.sh).
set -Eeuo pipefail
OUT="${1:?output directory needed}"
shift
(($#)) || { echo "no packages given" >&2; exit 1; }
rm -rf "$OUT"
mkdir -p "$OUT"
cp "$@" "$OUT/"
cd "$OUT"
apt-ftparchive packages . > Packages
gzip -9kn Packages
# written outside first, so Release does not list itself
apt-ftparchive \
    -o APT::FTPArchive::Release::Origin=FendarOS \
    -o APT::FTPArchive::Release::Label=FendarOS \
    -o APT::FTPArchive::Release::Suite=stable \
    -o APT::FTPArchive::Release::Codename=stable \
    -o APT::FTPArchive::Release::Description="FendarOS updates" \
    release . > ../Release.flat.$$
mv ../Release.flat.$$ Release
gpg --batch --yes --clearsign -o InRelease Release
gpg --batch --yes --armor --detach-sign -o Release.gpg Release
echo "flat update source ready: $(grep -c '^Package:' Packages) package(s)"
