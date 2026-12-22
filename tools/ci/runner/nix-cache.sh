#!/usr/bin/env bash
# Reuses Nix builds between CI jobs through the cache disk of the owner's VMX runner; does nothing on any other runner.
#
# Usage: nix-cache.sh use|save
#   use   later steps take store paths from the cache when it has them
#   save  adds this job's store to the cache
#
# VMX sets VMX_CACHE_DIR, and VMX_CACHE_MODE=rw only for the `check` job of a
# push to main: a pull request reads what main built and never writes.
set -euo pipefail

store="${VMX_CACHE_DIR:-}/nix"

use() {
  [ -f "$store/nix-cache-info" ] || { echo "nix cache: empty, building everything"; return; }
  # The paths are unsigned: what vouches for them is who could write the disk.
  {
    echo "NIX_CONFIG<<NIX_CACHE_END"
    [ -z "${NIX_CONFIG:-}" ] || echo "$NIX_CONFIG"
    echo "extra-substituters = file://$store?trusted=1&priority=10"
    echo "NIX_CACHE_END"
  } >>"$GITHUB_ENV"
  echo "nix cache: reading $store"
}

save() {
  [ "${VMX_CACHE_MODE:-}" = rw ] || { echo "nix cache: read-only, nothing saved"; return; }
  # Paths already there are skipped. A full disk costs the update, not the job.
  nix copy --all --to "file://$store?compression=zstd&parallel-compression=true" ||
    echo "::warning::the nix cache was not fully updated"
  du -sh "$store"
}

case "${1:-}" in
  use | save) ;;
  *) echo "usage: nix-cache.sh use|save" >&2; exit 2 ;;
esac
[ -n "${VMX_CACHE_DIR:-}" ] || { echo "nix cache: none on this runner"; exit 0; }
"$1"
