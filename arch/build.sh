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
pkgrel=${MC2_PKGREL:-1}
[[ $pkgrel =~ ^[1-9][0-9]*$ ]] || { echo 'MC2_PKGREL must be a positive integer' >&2; exit 1; }
prebuilt_liquid_glass=${MC2_LIQUID_GLASS_ARTIFACTS:-}
if [[ -n $prebuilt_liquid_glass ]]; then
    prebuilt_liquid_glass=$(realpath -e -- "$prebuilt_liquid_glass")
    expected_liquid_glass=90b2f00fdd5365b40c89e47b92ccb73219abcb6e
    if [[ -e "$source_dir/.git" ]]; then
        [[ $(git -C "$source_dir" rev-parse HEAD:local/liquid-glass) == "$expected_liquid_glass" ]] ||
            { echo 'Source pins a different Liquid Glass revision than the prebuilt artifacts' >&2; exit 1; }
    else
        [[ ${MC2_LIQUID_GLASS_REVISION:-} == "$expected_liquid_glass" ]] ||
            { echo "For a source archive without .git set MC2_LIQUID_GLASS_REVISION=$expected_liquid_glass" >&2; exit 1; }
    fi
    clear_bin="$prebuilt_liquid_glass/usr/local/bin/miniwm-usa-clear"
    glass_lib="$prebuilt_liquid_glass/usr/lib/libliquid_glass_core.so"
    [[ -f $clear_bin && -f $glass_lib ]] ||
        { echo 'Prebuilt Liquid Glass artifacts are incomplete' >&2; exit 1; }
    verify_sha() {
        local actual
        actual=$(sha256sum -- "$1")
        actual=${actual%% *}
        [[ $actual == "$2" ]] || { echo "SHA-256 mismatch for $1" >&2; exit 1; }
    }
    verify_sha "$clear_bin" a6bfac51952718f20bb34e8e760b60f8b06166dc6fd19422b069db55cf955072
    verify_sha "$glass_lib" ec50c20d6c4c612b53166eef32766f291fc2809916312a70c5ea9fefbef3d68b
fi
# Use the binary names expected by the launcher in the selected source release.
windowserver=mc2-windowserver
if ! grep -q '^mc2-windowserver mc2-windowserver-fx:' "$source_dir/backends/wayland/Makefile"; then
    windowserver=miniwm-seat-experiment
fi
make_targets=(all "$windowserver" "$windowserver-fx" mc2-session-services mc2-greeter-auth install install-gtk-menu)
if [[ -z $prebuilt_liquid_glass ]]; then
    make_targets+=(install-material-backend)
fi
make -j"${MC2_JOBS:-4}" -C "$source_dir/backends/wayland" "${make_targets[@]}" \
    DESTDIR="$stage" PREFIX=/usr/local
base="$source_dir/backends/wayland/experiments/persistent-seat"
root="$stage/usr/local/libexec/mc2-dde"
install -d "$root"
install -m755 "$source_dir/backends/wayland/$windowserver" "$source_dir/backends/wayland/$windowserver-fx" \
    "$source_dir"/backends/wayland/{mc2-session-services,mc2-greeter-auth} \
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
wallpapers="$stage/usr/local/share/miniwm/wallpapers"
# Preserve paths used by early packages and manual WindowServer configurations.
ln -s aqua-flow-light.mkv "$wallpapers/aqua_0001-0600.mkv"
ln -s aqua-flow-light.mkv "$wallpapers/aqua_0001-0600-light.mkv"
ln -s aqua-flow-dark.mkv "$wallpapers/aqua_0001-0600-dark.mkv"
for file in aqua-flow.mkv aqua-flow-light.mkv aqua-flow-dark.mkv aqua-flow-light.png aqua-flow-dark.png; do
    [[ -s "$wallpapers/$file" ]] || { echo "Missing Aqua Flow asset: $file" >&2; exit 1; }
done
# Fail closed if a later make install accidentally reintroduces other bundled wallpapers.
while IFS= read -r -d '' file; do
    case ${file##*/} in
        aqua-flow*.mkv|aqua-flow*.png|aqua_0001-0600*.mkv) ;;
        *) echo "Unexpected bundled wallpaper: $file" >&2; exit 1 ;;
    esac
done < <(find "$wallpapers" -mindepth 1 -maxdepth 1 -print0)
if [[ -n $prebuilt_liquid_glass ]]; then
    install -Dm755 "$glass_lib" "$stage/usr/lib/libliquid_glass_core.so"
    install -Dm755 "$clear_bin" "$stage/usr/local/bin/miniwm-usa-clear"
else
    install -d "$stage/usr/lib"
    mv "$stage/usr/local/lib/libliquid_glass_core.so" "$stage/usr/lib/"
fi
install -Dm755 "$scripts/mc2-nautilus-cairo" "$stage/usr/local/libexec/mc2-dde/mc2-nautilus-cairo"
install -Dm644 "$scripts/mc2-nautilus-cairo.hook" "$stage/usr/share/libalpm/hooks/mc2-nautilus-cairo.hook"
# Source archives may have CRLF line endings. Normalize only executable text
# files so installed shebangs remain valid on Unix (and binaries are untouched).
while IFS= read -r -d '' file; do
    if [[ $(head -c 2 "$file") == '#!' ]]; then
        sed -i 's/\r$//' "$file"
    fi
done < <(find "$stage" -type f -print0)
for tool in mc2-files mc2-developer; do
    [[ -x "$stage/usr/local/bin/$tool" ]] ||
        { echo "Missing executable in stage: $tool" >&2; exit 1; }
done
gtk_menu="$stage/usr/local/libexec/mc2-menu/gtk/libmc2gtkmenu.so"
[[ -f "$gtk_menu" && -r "$gtk_menu" ]] ||
    { echo "Missing or unreadable GTK menu module: $gtk_menu" >&2; exit 1; }
files_desktop="$stage/usr/local/share/applications/org.mc2.Files.IntegratedV1.desktop"
[[ -f "$files_desktop" ]] ||
    { echo 'Missing desktop entry: org.mc2.Files.IntegratedV1.desktop' >&2; exit 1; }
grep -Fxq 'Exec=mc2-files %u' "$files_desktop" ||
    { echo 'org.mc2.Files.IntegratedV1.desktop must launch mc2-files' >&2; exit 1; }
cd "$scripts"
MC2_SOURCE="$source_dir" MC2_STAGE="$stage" PKGEXT=.pkg.tar.zst makepkg "${@:3}"
