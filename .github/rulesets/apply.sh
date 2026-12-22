#!/usr/bin/env bash
# Creates or updates the repository's rulesets from the JSON files beside it, through gh api.
#
#   ./apply.sh [--dry-run] [owner/repo]    (default repo: islaos/isla)
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
dry=0
repo=islaos/isla

die() {
  echo "apply.sh: $*" >&2
  exit 1
}

parse_args() {
  local arg
  for arg in "$@"; do
    case $arg in
    --dry-run) dry=1 ;;
    */*) repo=$arg ;;
    *) die "usage: apply.sh [--dry-run] [owner/repo]" ;;
    esac
  done
}

# The repository's rulesets; a dry run goes on without them (GitHub answers
# 403 for a private repository of a free organization).
existing() {
  if gh api "repos/$repo/rulesets" 2>/dev/null; then
    return
  fi
  ((dry)) || die "cannot list the rulesets of $repo (private repository on a free plan, or no admin rights)"
  echo "apply.sh: cannot list the rulesets of $repo, assuming there are none" >&2
  echo '[]'
}

apply() {
  local file=$1 list=$2 name id method path
  name=$(jq -r .name "$file")
  id=$(jq -r --arg n "$name" 'map(select(.name == $n)) | .[0].id // empty' <<<"$list")
  method=POST path=repos/$repo/rulesets
  if [ -n "$id" ]; then
    method=PUT path=$path/$id
  fi
  if ((dry)); then
    echo "would $method $path ($name):"
    jq . "$file"
  else
    gh api --method "$method" "$path" --input "$file" >/dev/null
    echo "$method $path ($name): done"
  fi
}

main() {
  local file list
  parse_args "$@"
  list=$(existing | jq -c 'if type == "array" then . else [] end')
  for file in "$here"/*.json; do
    apply "$file" "$list"
  done
}

main "$@"
