#!/usr/bin/env bash
# Text from a region: grimblast's frozen-screen selection into a private file (or a region already cut, inside DIR), tesseract (ISLA_OCR_LANGS, Portuguese then English by default) on it at low priority; the text on stdout.
#
# Usage: ocr.sh DIR [FILE] (DIR a directory under $XDG_RUNTIME_DIR; made
# 0700. FILE, Capture's region of its frozen copy, must be a region.* file
# in DIR: then there is no selection). Exit: 0 read (the text may be
# empty), 10 cancelled (Escape in the selection), 11 failed, 143
# terminated. The capture is deleted however it ends but SIGKILL; a run
# killed that way leaves its file, which the next run sweeps once it is a
# minute old.
#
# grimblast and tesseract run in their own session (setsid) and the
# script waits for them in the background, so a SIGTERM here ends them at
# once: the whole group (grimblast, slurp, the freeze layer's hyprpicker,
# tesseract) is terminated, and the lock grimblast holds while it runs
# ($XDG_RUNTIME_DIR/.grimblast-wrapped.lock, which makes any later
# grimblast exit 2 at once) is removed with it.
set -u
dir=$1
lock="${XDG_RUNTIME_DIR:-/nonexistent}/.grimblast-wrapped.lock"
child=""
grabbing=0

umask 077
mkdir -p "$dir" || exit 11
find "$dir" -maxdepth 1 -name 'region.*' -mmin +1 -delete 2>/dev/null
# A lock left by a grimblast killed outright: over a minute old, and no
# grimblast alive to own it.
if [ -n "$(find "$lock" -maxdepth 0 -mmin +1 2>/dev/null)" ] && command -v pgrep >/dev/null &&
  ! pgrep -f '/\.grimblast-wrapped( |$)' >/dev/null; then
  rm -f "$lock"
fi

given=${2:-}
if [ -n "$given" ]; then
  case $given in
  "$dir"/region.*) f=$given ;;
  *) exit 11 ;;
  esac
else
  f=$(mktemp --suffix=.png "$dir/region.XXXXXX") || exit 11
fi
stop() {
  [ -n "$child" ] && kill -TERM -- "-$child" 2>/dev/null
  [ "$grabbing" = 1 ] && rm -f "$lock"
  exit 143
}
trap 'rm -f "$f"' EXIT
trap stop TERM INT HUP

# Runs "$@" in its own session and waits for it; its exit status.
run() {
  setsid "$@" &
  child=$!
  wait "$child"
  local s=$?
  child=""
  return "$s"
}

if [ -z "$given" ]; then
  grabbing=1
  run grimblast --freeze save area "$f" >/dev/null 2>&1
  s=$?
  grabbing=0
  case $s in
    0) ;;
    1) exit 10 ;;
    *) exit 11 ;;
  esac
fi
[ -s "$f" ] || exit 11
# Tesseract's automatic page segmentation (--psm 3): it reads a window or
# a single column the same as --psm 4, and keeps two columns apart (a
# region over two windows), which --psm 4 merges line by line.
run env OMP_THREAD_LIMIT=1 nice -n 19 tesseract "$f" - -l "${ISLA_OCR_LANGS:-por+eng}" 2>/dev/null || exit 11
