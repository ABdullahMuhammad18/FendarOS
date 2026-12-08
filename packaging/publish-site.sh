#!/bin/bash
# Publish SITE as the "apt" branch (one commit, replacing the previous one, so
# the branch never grows). Run in GitHub Actions with GH_TOKEN set.
#   packaging/publish-site.sh SITE "message"
set -Eeuo pipefail
SITE="${1:?site directory needed}"
MSG="${2:-FendarOS update source}"
: "${GH_TOKEN:?GH_TOKEN needed}" "${GITHUB_REPOSITORY:?}"
cd "$SITE"
rm -rf .git
git init -q -b apt
git add -A
git -c user.name="FendarOS build" -c user.email="updates@fendaro.online" commit -qm "$MSG"
git push -qf "https://x-access-token:${GH_TOKEN}@github.com/${GITHUB_REPOSITORY}.git" apt
echo "published the apt branch: $MSG"
