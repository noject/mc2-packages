#!/usr/bin/env bash
set -euo pipefail
source_dir=$(realpath -- "${1:?Usage: bash arch/build.sh MC2_SOURCE STAGE}")
stage=$(realpath -m -- "${2:?Specify an empty staging directory}")
scripts=$(cd -- "$(dirname -- "$0")" && pwd)
[[ -z $(ls -A -- "$stage" 2>/dev/null) ]] || { echo 'Stage must be empty' >&2; exit 1; }
[[ $(<"$source_dir/VERSION") == $(<"$source_dir/assets/VERSION") ]] ||
    { echo 'MC² and asset versions differ' >&2; exit 1; }
if [[ -d "$source_dir/.git" ]]; then
    [[ $(git -C "$source_dir/assets" rev-parse HEAD) == $(git -C "$source_dir" rev-parse HEAD:assets) ]] ||
        { echo 'Asset submodule differs from the release commit' >&2; exit 1; }
    git -C "$source_dir/assets" diff --quiet HEAD
fi
make -j"${MC2_JOBS:-4}" -C "$source_dir/backends/wayland" all miniwm-seat-experiment miniwm-seat-experiment-fx mc2-session-services mc2-greeter-auth \
    install install-material-backend DESTDIR="$stage" PREFIX=/usr/local
base="$source_dir/backends/wayland/experiments/persistent-seat"
root="$stage/usr/local/libexec/mc2-dde"
install -d "$root"
install -m755 "$source_dir"/backends/wayland/{miniwm-seat-experiment,miniwm-seat-experiment-fx,mc2-session-services,mc2-greeter-auth} \
    "$base"/{mc2-windowserver-launch,mc2-xwayland-launch} "$root/"
install -m644 "$base"/{connect.py,mc2-dde-vt.py,session-manager.py} "$root/"
for unit in "$base"/systemd/mc2-dde-*.{service,socket}; do
    install -Dm644 "$unit" "$stage/usr/lib/systemd/system/${unit##*/}"
done
sed -i '/^EnvironmentFile=/i Environment=MC2_CLEAR_RENDERER=/usr/local/bin/miniwm-usa-clear MC2_XWAYLAND_LAUNCHER=/usr/local/libexec/mc2-dde/mc2-xwayland-launch' \
    "$stage/usr/lib/systemd/system/mc2-dde-windowserver.service"
install -Dm644 "$base/systemd/mc2-greeter.pam" "$stage/etc/pam.d/mc2-greeter"
install -Dm644 "$base/systemd/mc2-windowserver.conf" "$stage/usr/lib/sysusers.d/mc2-windowserver.conf"
install -Dm644 "$source_dir/LICENSE" "$stage/usr/share/licenses/mc2/LICENSE"
ln -s aqua-flow.mkv "$stage/usr/local/share/miniwm/wallpapers/aqua_0001-0600.mkv"
install -d "$stage/usr/lib"
mv "$stage/usr/local/lib/libliquid_glass_core.so" "$stage/usr/lib/"
cd "$scripts"
MC2_SOURCE="$source_dir" MC2_STAGE="$stage" PKGEXT=.pkg.tar.zst makepkg "${@:3}"
