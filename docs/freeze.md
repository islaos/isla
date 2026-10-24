# If the island freezes

Press **Ctrl+Alt+Backspace**. It runs `isla-restart`, which kills the whole
`quickshell.service` unit with SIGKILL and starts it again; the island is
back in a few seconds.

- It works while the island holds the keyboard (the launcher open, a
  surface left on screen by a crash): Hyprland matches its binds before a
  key reaches any client, and the bind ignores a window's shortcut
  inhibitor.
- SIGKILL also aborts a core dump still being written, which is what kept
  the screen frozen after a crash: the kernel stops dumping once a fatal
  signal is pending (`dump_interrupted()` in `fs/coredump.c`). That crash's
  dump is then incomplete or missing.
- It never calls `qs`, which may be frozen too, and never touches
  `isla-lock.service`: under the lock screen the key does nothing, and a
  restart never unlocks the session.
