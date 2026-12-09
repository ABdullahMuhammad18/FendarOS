#!/bin/bash
# Put the flat update source (make-flat.sh) on the "updates" release.
#
#   packaging/publish-flat.sh DIR
#
# Needs GH_TOKEN with write access. The packages go up first and the signed
# index last, so a PC never sees an index that names a missing package. The
# two newest packages are kept.
set -Eeuo pipefail
DIR="${1:?directory needed}"
TAG=updates
if ! gh release view "$TAG" >/dev/null 2>&1; then
    gh release create "$TAG" --prerelease --latest=false \
        --title "FendarOS update channel (not a download)" \
        --notes "FendarOS PCs download their updates from here. To install FendarOS, download the newest \"Build\" release instead."
fi
gh release upload "$TAG" "$DIR"/*.deb --clobber
gh release upload "$TAG" "$DIR/Packages" "$DIR/Packages.gz" --clobber
gh release upload "$TAG" "$DIR/Release" "$DIR/Release.gpg" "$DIR/InRelease" --clobber
gh release view "$TAG" --json assets --jq '.assets[].name' \
    | grep '^fendaros_.*_all\.deb$' | sort -V | head -n -2 \
    | while read -r old; do gh release delete-asset "$TAG" "$old" -y; done
echo "published to the $TAG release"
