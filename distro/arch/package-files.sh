#!/usr/bin/env bash
# package-files: the rest of the isla package that is not compiled: scripts, units, Hyprland snippet, desktop, D-Bus and portal files, PAM service, icons and dictionaries; PKGBUILD's package_isla runs it.
# Usage: package-files.sh SRC_ROOT PKGDIR
set -euo pipefail
src=$1 pkg=$2
arch=$src/distro/arch
mods=$src/modules

# A script of modules/ as an executable: its header comment alone has no shebang.
script() { {
  printf '#!/usr/bin/env bash\nset -euo pipefail\n'
  cat "$1"
} >"$2" && chmod 755 "$2"; }

install -d "$pkg/usr/bin" "$pkg/usr/lib/isla" "$pkg/usr/share/isla"
install -m755 "$arch"/bin/* "$pkg/usr/bin/"
install -m755 "$arch/isla-setup" "$pkg/usr/bin/isla-setup"
mv "$pkg/usr/bin/isla-idle-settings" "$pkg/usr/lib/isla/"
script "$mods/lock/isla-lock-session.sh" "$pkg/usr/lib/isla/isla-lock-session"
script "$mods/clip-store.sh" "$pkg/usr/lib/isla/isla-clip-store"
script "$mods/lock/isla-lock.sh" "$pkg/usr/bin/isla-lock"
script "$mods/lock/lock-bake.sh" "$pkg/usr/bin/isla-lock-bake"
script "$mods/share-picker.sh" "$pkg/usr/bin/isla-share-picker"
script "$src/packages/isla-launch/launch.sh" "$pkg/usr/bin/isla-launch"
install -m755 "$mods/shot-fallback.sh" "$pkg/usr/bin/isla-shot-fallback"

install -Dm644 "$arch"/units/* -t "$pkg/usr/lib/systemd/user/"
cat "$mods/hyprland.lua" "$arch/hyprland-arch.lua" >"$pkg/usr/share/isla/hyprland.lua"
install -Dm644 "$arch/desktop"/*.desktop -t "$pkg/usr/share/applications/"
install -Dm644 "$arch/isla-files.portal" "$pkg/usr/share/xdg-desktop-portal/portals/isla.portal"
for name in org.freedesktop.FileManager1 org.freedesktop.impl.portal.desktop.isla; do
  printf '[D-BUS Service]\nName=%s\nExec=/usr/bin/isla-files wake %s\n' "$name" "$name" |
    install -Dm644 /dev/stdin "$pkg/usr/share/dbus-1/services/$name.service"
done
printf '#%%PAM-1.0\nauth include system-auth\naccount include system-auth\n' |
  install -Dm644 /dev/stdin "$pkg/etc/pam.d/isla-lock"

# The icon theme: the tile style, with the mono glyphs again as isla-mono-*.
theme=$pkg/usr/share/icons/Isla
install -d "$theme/scalable/apps" "$theme/18x18/apps"
cp "$src"/icons/tile/scalable/*/*.svg "$theme/scalable/apps/"
cp "$src"/icons/tile/small/*/*.svg "$theme/18x18/apps/"
for f in "$src"/icons/mono/scalable/*/*.svg; do cp "$f" "$theme/scalable/apps/isla-mono-${f##*/}"; done
for f in "$src"/icons/mono/small/*/*.svg; do cp "$f" "$theme/18x18/apps/isla-mono-${f##*/}"; done
install -m644 "$arch/icon-theme.index" "$theme/index.theme"

# Spell checking for the web views, from the hunspell dictionaries installed at build time.
dicts=$pkg/usr/share/isla/qtwebengine_dictionaries
install -d "$dicts"
for pair in en_US:en-US pt_BR:pt-BR; do
  dic=/usr/share/hunspell/${pair%%:*}.dic
  [ -f "$dic" ] && /usr/lib/qt6/qwebengine_convert_dict "$dic" "$dicts/${pair##*:}.bdic"
done
exit 0
