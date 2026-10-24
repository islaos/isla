# The Settings app's About facts, one "key<TAB>value" line each: the NixOS generation and when it was switched to, nixpkgs' date, Hyprland's and Quickshell's versions, Isla's revision and the GPU driver.
# shellcheck shell=sh
#
# Run by AboutFacts when the About section opens, with the island's
# Quickshell as the parent process and Isla's shell folder as $1. Every
# probe is optional: a missing one prints nothing and the page says so.

shell_dir=${1:-}

link=$(readlink /nix/var/nix/profiles/system 2>/dev/null) && {
  printf 'generation\t%s\n' "$(printf '%s' "$link" | sed -n 's/^system-\([0-9]*\)-link$/\1/p')"
  printf 'switched\t%s\n' "$(stat -c %Y "/nix/var/nix/profiles/$link" 2>/dev/null)"
}
command -v nixos-version >/dev/null 2>&1 && printf 'nixos\t%s\n' "$(nixos-version 2>/dev/null)"
command -v hyprctl >/dev/null 2>&1 && printf 'hyprland\t%s\n' "$(hyprctl -j version 2>/dev/null | tr -d '\n')"
printf 'quickshell\t%s\n' "$("$(readlink "/proc/$PPID/exe")" --version 2>/dev/null | head -n 1)"

# Home Manager writes the flake's revision here (modules/home.nix); a
# checkout (the sandbox) names its branch and commit instead.
rev=$(cat "${XDG_DATA_HOME:-$HOME/.local/share}/isla/rev" 2>/dev/null)
if [ -z "$rev" ] && [ -n "$shell_dir" ]; then
  rev=$(git -C "$shell_dir" rev-parse --short HEAD 2>/dev/null)
  branch=$(git -C "$shell_dir" rev-parse --abbrev-ref HEAD 2>/dev/null)
  [ -n "$rev" ] && [ -n "$branch" ] && rev="$branch at $rev"
fi
printf 'isla\t%s\n' "$rev"

for d in /sys/class/drm/card*/device/driver; do
  [ -e "$d" ] && basename "$(readlink "$d")"
done | sort -u | while read -r driver; do
  version=$(cat "/sys/module/$driver/version" 2>/dev/null)
  model=""
  if [ "$driver" = nvidia ]; then
    model=$(sed -n 's/^Model:[[:space:]]*//p' /proc/driver/nvidia/gpus/*/information 2>/dev/null | head -n 1)
  fi
  printf 'gpu\t%s|%s|%s\n' "$driver" "$version" "$model"
done
