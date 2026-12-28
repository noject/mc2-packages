# MC² Arch package repository

This repository publishes signed packages for x86_64. MC² uses its own
release version. The code pins the matching assets commit, and the package
requires the exact approved WhiteSur version.

## Enable this repository

Download the public key from this repository and verify its fingerprint
against the one below before trusting it. The private key remains on the
signing machine.

```bash
gpg --show-keys --with-fingerprint mc2-arch-signing.asc
sudo pacman-key --add mc2-arch-signing.asc
sudo pacman-key --lsign-key 1F3E674C6AD647101736F3C95834AD8B54A3AF36
sudo install -Dm644 arch/mc2.conf /etc/pacman.d/mc2.conf
sudoedit /etc/pacman.conf
```

Add the following line once at the end of /etc/pacman.conf.

```ini
Include = /etc/pacman.d/mc2.conf
```

Run `sudo pacman -Syu mc2-desktop` for the standard installation with wallpapers.
If you are upgrading an installation that previously bundled its wallpapers,
run `sudo pacman -Syu mc2-wallpapers` once to keep them. Subsequent upgrades
use `sudo pacman -Syu`. The package replaces the old mc2-wayland-personal package.
The package and the repository databases require trusted signatures.
Pacman reads the signed repository from repo/x86_64 on main. The release
page also provides the package files and the WhiteSur source archive.

If this is the first install, create /etc/mc2 with `sudo install -d /etc/mc2` and set MINIWM_EXPERIMENT_UID in
/etc/mc2/windowserver.conf to the local account UID (`id -u` as that user);
then enable the greeter with `sudo systemctl enable mc2-dde-windowserver.service`.
Use a seat free of other display managers and reboot. MC² reserves tty4 and
tty5. Open tty3 for maintenance. Existing installations retain their
WindowServer configuration and autostart.

WhiteSur is the default for new configurations. The optional mc2-wallpapers
package owns static PNGs, Graphite Motion and Aqua Flow under
/usr/local/share/miniwm/wallpapers. Remove it with `sudo pacman -R mc2-wallpapers`
to keep MC² without its bundled wallpapers.
To select Aqua Flow as the default moving background, put
`MINIWM_VIDEO_WALLPAPER=/usr/local/share/miniwm/wallpapers/aqua-flow.mkv`
in /etc/mc2/windowserver.conf. Aqua Flow uses the MC² personal-use license.

## Install notes

`sudo pacman -Syu` updates MC². MC² Files (`mc2-files`) is part of the `mc2`
package and is not a separate package. After saving your work, reboot to update
a running shell. MC² Files does not replace Nautilus. The Wayland executables
are now `mc2-session`, `mc2-wayland` and `mc2-fx`.
Run `mc2-developer on` to enable developer mode in the FBI and Dock
application catalog (off by default); `mc2-developer off` and
`mc2-developer status` disable it and show the current state.

## Publish a release

On the Arch build host, check out an exact MC² commit, initialize assets and
the Liquid Glass backend at their pinned revisions, then run
`bash arch/build.sh /path/to/mc2 /path/to/empty-stage`.
If the host has no Rust toolchain, verify the signature of the `mc2-0.1.2-13`
package, extract it separately and pass its root as
`MC2_LIQUID_GLASS_ARTIFACTS=/path/to/extracted` so the two Liquid Glass files
come from there instead of a source build. For a `git archive` source without
`.git`, also set
`MC2_LIQUID_GLASS_REVISION=90b2f00fdd5365b40c89e47b92ccb73219abcb6e` from
`git ls-tree` of the release commit. When reusing artifacts, the script always
verifies both SHA-256 values and the pinned Liquid Glass revision. Set
`MC2_PKGREL=14` for this release; the existing `mc2-wallpapers` version stays
unchanged.
Build WhiteSur from the pinned PKGBUILD under assets/icons/whitesur.
Place its verified source archive in sources/ for upload alongside the release.
Sign all three packages and create the signed repository with arch/sign-repo.sh
using the dedicated keyring. Write repo/x86_64/BUILD-INFO.txt with the MC²,
asset and Liquid Glass commits. Commit the signed files and tag that commit
with the MC² release version. GitHub Actions verifies the detached signatures
and publishes the ready repository as the latest GitHub Release.
