#!/usr/bin/env bash
# Builds one CI job's share of the flake's checks: a heavy one alone, or every other one together.
#
# Usage: flake-checks.sh SHARE JOBS
#   SHARE  a name in `heavy`, or `rest`: every check not in it, so a new check
#          runs by existing
#   JOBS   how many jobs share the checks: it fails when they are too few for
#          every heavy one. It cannot see a share named twice
set -euo pipefail

# The ones that take minutes. Alone, each has the whole machine.
heavy=(isla-native isla-wallpaper-player-fuzz native-warnings)
share=$1 jobs=$2
set=.#checks.x86_64-linux

[ "$jobs" -eq $((${#heavy[@]} + 1)) ] || {
  echo "flake-checks: $jobs jobs for ${#heavy[@]} heavy checks and the rest" >&2
  exit 1
}

if [ "$share" = rest ]; then
  names=$(nix eval --raw "$set" --apply \
    'checks: builtins.concatStringsSep "\n" (builtins.attrNames checks)')
  mapfile -t names < <(grep -vxF -f <(printf '%s\n' "${heavy[@]}") <<<"$names")
elif printf '%s\n' "${heavy[@]}" | grep -qxF -- "$share"; then
  names=("$share")
else
  echo "flake-checks: $share is not a heavy check" >&2
  exit 1
fi

echo "building: ${names[*]}"
nix build --no-link -L --keep-going --max-jobs 2 --cores 3 "${names[@]/#/$set.}"
