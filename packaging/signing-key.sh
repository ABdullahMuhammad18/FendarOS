#!/bin/bash
# FendarOS's update signing key, kept encrypted on the "apt" branch.
#
#   packaging/signing-key.sh SITE KEYRING
#     SITE     a checkout of the "apt" branch (key/ holds the encrypted key)
#     KEYRING  where to write the public key (binary), for the package and the ISO
#
# Needs FENDAROS_KEY_PASSPHRASE (a repository secret only the owner knows).
# The first time, it makes a new key and stores it in SITE/key, encrypted with
# that passphrase; afterwards it unlocks the stored key. The key ends up in
# $GNUPGHOME for signing. Prints "new" or "existing".
set -Eeuo pipefail
SITE="${1:?site directory needed}"
KEYRING="${2:?keyring path needed}"
: "${FENDAROS_KEY_PASSPHRASE:?FENDAROS_KEY_PASSPHRASE is not set}"
: "${GNUPGHOME:?set GNUPGHOME to a private directory}"
mkdir -p "$SITE/key" "$GNUPGHOME"
chmod 700 "$GNUPGHOME"
sealed="$SITE/key/signing-key.asc.gpg"
if [[ -s "$sealed" ]]; then
    gpg --batch --quiet --pinentry-mode loopback --passphrase-fd 3 --decrypt "$sealed" 3<<<"$FENDAROS_KEY_PASSPHRASE" \
        | gpg --batch --quiet --import
    state=existing
else
    gpg --batch --quiet --passphrase '' --quick-generate-key "FendarOS updates <updates@fendaro.online>" ed25519 sign 0
    gpg --batch --armor --export-secret-keys \
        | gpg --batch --quiet --symmetric --cipher-algo AES256 --s2k-digest-algo SHA512 --s2k-count 65011712 \
              --pinentry-mode loopback --passphrase-fd 3 --armor -o "$sealed" 3<<<"$FENDAROS_KEY_PASSPHRASE"
    state=new
fi
gpg --batch --export > "$KEYRING"
gpg --batch --armor --export > "$SITE/key/fendaros-archive-keyring.asc"
gpg --batch --list-keys --with-colons | awk -F: '/^fpr/ { print $10; exit }' > "$SITE/key/fingerprint"
echo "$state"
