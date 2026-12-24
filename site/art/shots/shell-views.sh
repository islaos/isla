# The pictures shell.sh takes, sourced by it after shell-lib.sh.
# shellcheck shell=bash disable=SC2154

take_switcher() { # theme
  ipc isla-switcher next
  sleep 2
  grab "$out/open/switcher-$1.webp" 2560x760+0+420 1440
  box key Escape >/dev/null
  sleep 1
}

take_overview() { # theme
  ipc isla-overview open
  sleep 6
  grab "$out/open/overview-$1.webp" 2560x700+0+450 1440
  ipc isla-overview close
  sleep 1
}

take_capture() { # theme
  ipc isla-capture open screenshot
  sleep 2
  grab "$out/capture/bar-$1.webp" 2560x200+0+0 1440
  box key Escape >/dev/null
  sleep 1
  take_annotate "$1"
}

# An arrow and a box around the last test result, drawn with the pointer.
take_annotate() { # theme
  ipc isla-annotate open
  sleep 2
  ipc isla-annotate tool arrow
  sleep 1
  box drag 1938 516 1810 462 1680 408 >/dev/null
  sleep 1
  ipc isla-annotate tool box
  sleep 1
  box drag 1316 359 1490 378 1662 398 >/dev/null
  sleep 3
  grab "$out/capture/annotate-$1.webp" 2560x780+0+0 1440
  box key Escape >/dev/null
  sleep 1
}

# Mail and the Wallpaper page, on an empty workspace.
take_panels() { # theme
  box hyprctl dispatch 'hl.dsp.focus({ workspace = "5" })' >/dev/null
  box move 20 700 >/dev/null
  ipc isla openMail DP-2 ""
  sleep 4
  grab_island "$out/answer/mail-$1.webp" 1768x1156+396+0 1240
  box key Escape >/dev/null
  sleep 1
  ipc isla-wallpaper open
  sleep 4
  grab_island "$out/run/wallpaper-$1.webp" 1280x1375+640+0 760
  box key Escape >/dev/null
  box hyprctl dispatch 'hl.dsp.focus({ workspace = "1" })' >/dev/null
  sleep 1
}
