#!/usr/bin/env bash
set -euo pipefail
out=$(realpath -m -- "${1:?Usage: bash arch/sign-repo.sh OUTPUT MC2_PACKAGE WHITESUR_PACKAGE}")
mc2=$(realpath -e -- "${2:?Specify the MC² package}")
white=$(realpath -e -- "${3:?Specify the WhiteSur package}")
fingerprint=1F3E674C6AD647101736F3C95834AD8B54A3AF36
: "${GNUPGHOME:?Set GNUPGHOME to the release signing keyring}"
: "${MC2_SIGN_PASSPHRASE_FILE:?Set the path to the release key passphrase file}"
[[ ${mc2##*/} == mc2-*-x86_64.pkg.tar.zst && ${white##*/} == whitesur-icon-theme-*-any.pkg.tar.zst ]]
mkdir -- "$out"
target="$out/x86_64"
mkdir -- "$target"
cp -- "$mc2" "$white" "$target/"
cd -- "$target"
sign() {
    gpg --batch --pinentry-mode loopback --passphrase-file "$MC2_SIGN_PASSPHRASE_FILE" \
        --local-user "$fingerprint" --detach-sign -- "$1"
}
for file in *.pkg.tar.zst; do sign "$file"; done
repo-add mc2.db.tar.gz ./*.pkg.tar.zst
for kind in db files; do
    rm -- "mc2.$kind"
    mv -- "mc2.$kind.tar.gz" "mc2.$kind"
    sign "mc2.$kind"
done
