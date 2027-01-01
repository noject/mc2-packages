# MC² Arch package repository

This repository publishes signed packages for x86_64. MC² uses its own
release version. The code pins the matching assets commit, and the package
requires the exact approved WhiteSur version.

## Установка на Arch Linux с Hyprland

Репозиторий рассчитан на Arch Linux x86_64. MC² использует свой экран входа.
Hyprland можно оставить установленным и вернуться к нему через прежний способ входа.

Скачайте ключ и конфигурацию репозитория в текущий каталог.

```bash
curl -fLO https://raw.githubusercontent.com/noject/mc2-packages/main/mc2-arch-signing.asc
curl -fLO https://raw.githubusercontent.com/noject/mc2-packages/main/arch/mc2.conf
gpg --show-keys --with-fingerprint mc2-arch-signing.asc
```

Сверьте отпечаток ключа целиком. Он должен быть
`1F3E674C6AD647101736F3C95834AD8B54A3AF36`.
Добавьте ключ в pacman только при совпадении.

```bash
sudo pacman-key --add mc2-arch-signing.asc
sudo pacman-key --lsign-key 1F3E674C6AD647101736F3C95834AD8B54A3AF36
sudo install -Dm644 mc2.conf /etc/pacman.d/mc2.conf
sudoedit /etc/pacman.conf
```

Добавьте эту строку один раз в конец `/etc/pacman.conf`.
Если секция `[mc2]` уже подключена, используйте существующую запись.

```ini
Include = /etc/pacman.d/mc2.conf
```

Перед установкой запишите состояние консолей tty4 и tty5. Оно пригодится,
если захотите вернуться к прежней схеме входа. Вывод `masked` или
`masked-runtime` означает, что соответствующая консоль уже заблокирована.

```bash
systemctl is-enabled getty@tty4.service getty@tty5.service
```

Обновите систему и установите группу MC² с обоями. Если pacman попросит
выбрать пакеты группы, нажмите Enter. Обои Aqua Flow устанавливаются также
автоматически как обязательная зависимость `mc2`.

```bash
sudo pacman -Syu mc2-desktop
```

При первой установке выполните `id -u` от имени пользователя, который
будет входить в MC². Запишите полученное число в
`/etc/mc2/windowserver.conf` через редактор.

```bash
id -u
sudo mkdir -p /etc/mc2
sudoedit /etc/mc2/windowserver.conf
```

Если файл уже есть, сохраните его остальные настройки. Добавьте или
отредактируйте строку `MC2_EXPERIMENT_UID=1000`, подставив свой UID
вместо `1000`.

Перед переключением нажмите Ctrl+Alt+F3 и проверьте, что можете войти в
консоль на tty3. Затем проверьте, как сейчас запускается Hyprland.

```bash
systemctl status display-manager.service --no-pager
systemctl get-default
```

Если используется менеджер входа, запишите имя его службы из первой строки
вывода и отключите её автозапуск. Например, для SDDM выполните
`sudo systemctl disable sddm.service`. Для другого менеджера подставьте его
службу. Команда без `--now` оставит текущий сеанс открытым до перезагрузки.
Если вы запускаете Hyprland из TTY вручную, пропустите этот шаг.

Включите экран входа MC². Служба запускается через `graphical.target`.
Если `systemctl get-default` показала `multi-user.target`, запишите это
значение и выполните `sudo systemctl set-default graphical.target`.

```bash
sudo systemctl enable mc2-dde-windowserver.service
```

Сохраните работу и перезагрузите компьютер командой `sudo reboot`.
На экране MC² войдите под локальной учётной записью с UID, который указали
в конфигурации.

Чтобы вернуть прежний вход, нажмите Ctrl+Alt+F3, войдите в tty3 и выполните
`sudo systemctl disable mc2-dde-windowserver.service`. Включите записанную
службу менеджера входа, например `sudo systemctl enable sddm.service`.
Если запускали Hyprland из TTY, пропустите включение службы. Если меняли
целевой режим загрузки с `multi-user.target`, восстановите его командой
`sudo systemctl set-default multi-user.target`.

Пакет MC² блокирует обычный консольный вход на tty4 и tty5 при установке
и при каждом обновлении. Если после возврата нужны эти консоли, снимите
блокировку только с тех, которые были доступны до установки. Например,
для tty4 выполните `sudo systemctl unmask getty@tty4.service`.
Сохраните блокировки, которые были установлены ранее, и учитывайте, что
следующее обновление MC² снова заблокирует tty4 и tty5. Затем выполните
`sudo reboot` и войдите в Hyprland прежним способом.

## Обновление установленного MC²

Выполните `sudo pacman -Syu`, сохраните работу и перезагрузите компьютер,
чтобы запустить новые версии оболочки и WindowServer. Настройка
`windowserver.conf` и автозапуск службы сохраняются.
Пакет `mc2` заменяет прежний `mc2-wayland-personal`. Репозиторий `[mc2]`
должен быть подключён по инструкции выше;
для ранее установленных вручную пакетов это требуется сделать один раз.
Начиная с 0.1.2-17 пакет обоев устанавливается и обновляется автоматически,
в том числе если раньше он не был установлен. Не используйте отдельное `pacman -Sy`:
обновляйте систему целиком через `sudo pacman -Syu`.

При обновлении с MiniWM пакет считывает прежний UID из
`/etc/mc2/windowserver.conf` и добавляет `MC2_EXPERIMENT_UID`, если новый
ключ ещё не задан. При первом входе MC² переносит настройки и импортированные
обои в новые каталоги и сохраняет исходные файлы.

Pacman проверяет подписи пакетов и баз репозитория, опубликованных в
`repo/x86_64` ветки `main`. Файлы пакетов и архив исходников WhiteSur
также доступны на странице выпусков.

WhiteSur is the default icon theme for new configurations. The required
mc2-wallpapers package contains only Aqua Flow: matching light and dark
five-second, 2560×1440, 120 fps videos, with PNG fallback frames/previews.
Graphite, Graphite Motion, Northern Blue and Warm Sand are no longer bundled.
Pacman removes the old package-owned files on upgrade; private photos and
wallpaper settings are not deleted or rewritten.

Aqua Flow is the default background for new configurations; it follows the
light/dark appearance automatically. Existing wallpaper selections and
/etc/mc2/windowserver.conf are preserved. To return to the new default, use
`mc2-settings-cli reset wallpaper.path` inside an MC² session. Set
`MC2_VIDEO_WALLPAPER` in windowserver.conf to override the default video,
or set it to an empty value to use the matching Aqua Flow still frame.
Existing `MINIWM_VIDEO_WALLPAPER` settings still work when the new key is absent. Old
`aqua-flow.mkv` and `aqua_0001-0600*.mkv` paths remain compatible.
Aqua Flow uses the MC² personal-use license.

## Install notes

MC² Files (`mc2-files`) is part of the `mc2`
package. MC² Files does not replace Nautilus. The Wayland executables
are now `mc2-session`, `mc2-wayland` and `mc2-fx`.
Run `mc2-developer on` to enable developer mode in the FBI and Dock
application catalog (off by default); `mc2-developer off` and
`mc2-developer status` disable it and show the current state.

The default file-manager chooser uses distinct product names: **MC² Files**,
**Nautilus** and **Dolphin**, rather than two identical localized “Files” entries.

![Default application settings](screenshots/default-file-managers.png)

Foot is an optional terminal emulator, not a required dependency. You may
use a different terminal and select it in Settings → Default Applications.
Changing package dependencies does not uninstall an existing Foot installation.

## Publish a release

On the Arch build host, check out an exact MC² commit, initialize assets and
the Liquid Glass backend at their pinned revisions, then run
`bash arch/build.sh /path/to/mc2 /path/to/empty-stage`.
If the host has no Rust toolchain, verify the signature of the `mc2-0.1.2-21`
package, extract it separately and pass its root as
`MC2_LIQUID_GLASS_ARTIFACTS=/path/to/extracted` so the two Liquid Glass files
come from there instead of a source build. For a `git archive` source without
`.git`, also set
`MC2_LIQUID_GLASS_REVISION=90b2f00fdd5365b40c89e47b92ccb73219abcb6e` from
`git ls-tree` of the release commit. When reusing artifacts, the script always
verifies both SHA-256 values and the pinned Liquid Glass revision. Set
`MC2_PKGREL=22` for this release. Both split packages use that release number;
`mc2` requires the matching `mc2-wallpapers` version.
Build WhiteSur from the pinned PKGBUILD under assets/icons/whitesur.
Place its verified source archive in sources/ for upload alongside the release.
Sign all three packages and create the signed repository with arch/sign-repo.sh
using the dedicated keyring. Write repo/x86_64/BUILD-INFO.txt with the MC²,
asset and Liquid Glass commits. Commit the signed files and open a PR to
`main`. The signed repository becomes available to `sudo pacman -Syu` as soon as
the PR is merged; a GitHub Release is not required for pacman updates.
Tag the merged commit with `v0.1.2-22`. GitHub Actions verifies the detached signatures
and publishes the ready repository as the latest GitHub Release.

## Aqua Flow previews

The wallpaper gallery shows one Aqua Flow entry with both variants;
private photos can still be added separately.

![Aqua Flow wallpaper gallery](screenshots/wallpaper-gallery.png)

[Light desktop](screenshots/aqua-flow-light.png) ·
[Dark desktop](screenshots/aqua-flow-dark.png)

See [BUILD-INFO.txt](repo/x86_64/BUILD-INFO.txt) for exact revisions,
verification results and known pre-existing test/environment failures.
