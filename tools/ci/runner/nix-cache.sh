#!/usr/bin/env bash
# Reuses Nix builds between CI jobs: from the cache disk of the owner's VMX runner, or from the folder actions/cache restores on GitHub's.
#
# Usage: nix-cache.sh use|save
#   use   later steps take store paths from the cache when it has them
#   save  adds what this job built to the cache
#
# Only a push to main writes: VMX says so with VMX_CACHE_MODE=rw, the workflow
# with NIX_CACHE_MODE=rw. A pull request reads what main built.
set -euo pipefail

if [ -n "${VMX_CACHE_DIR:-}" ]; then
  store="$VMX_CACHE_DIR/nix" mode="${VMX_CACHE_MODE:-ro}"
else
  store="$RUNNER_TEMP/nix-cache" mode="${NIX_CACHE_MODE:-ro}"
  # The owner's runner without its disk: the folder dies with the machine.
  [ "${RUNNER_ENVIRONMENT:-}" != self-hosted ] || mode=ro
fi

use() {
  [ -f "$store/nix-cache-info" ] || {
    echo "nix cache: empty, building everything"
    return
  }
  # The paths are unsigned: what vouches for them is who could write the cache.
  {
    echo "NIX_CONFIG<<NIX_CACHE_END"
    [ -z "${NIX_CONFIG:-}" ] || echo "$NIX_CONFIG"
    echo "extra-substituters = file://$store?trusted=1&priority=10"
    # A damaged entry is built again instead of failing the job.
    echo "fallback = true"
    echo "NIX_CACHE_END"
  } >>"$GITHUB_ENV"
  echo "nix cache: reading $store, $(du -sh "$store" | cut -f1)"
}

save() {
  [ "$mode" = rw ] || {
    echo "nix cache: read-only, nothing saved"
    return
  }
  # Paths already there are skipped. A full disk costs the update, not the job.
  python3 "$(dirname "$0")/nix_cache_copy.py" "$store" ||
    echo "::warning::the nix cache was not fully updated"
  [ ! -d "$store" ] || du -sh "$store"
}

case "${1:-}" in
use | save) "$1" ;;
*)
  echo "usage: nix-cache.sh use|save" >&2
  exit 2
  ;;
esac
