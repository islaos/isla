# isla-sandbox start: the environment the sandbox's programs run with (write_env).
# sandbox, fakes_dir and the start_* switches are globals of isla-sandbox.sh and start.sh.
# shellcheck shell=bash disable=SC2154

# What the sandbox keeps of the service's environment, NUL separated.
kept_service_env() {
  # The service's GPU pins (NVIDIA's EGL vendor and Vulkan ICD) would
  # leave the sandbox, which renders on another card, with no driver. Its
  # spell checking dictionaries give way to the checkout's (default.nix).
  # Its texts (Isla.I18n) come after the checkout's, whose keys the shell names.
  # The bus and audio addresses and config dirs are the sandbox's own or
  # the defaults (which resolve inside the sandbox's XDG dirs).
  service_env | grep -zvE '^(WAYLAND_DISPLAY|DISPLAY|HYPRLAND_INSTANCE_SIGNATURE|DBUS_(SESSION|SYSTEM)_BUS_ADDRESS|XDG_RUNTIME_DIR|SSH_AUTH_SOCK|XDG_(CONFIG|STATE|CACHE|DATA)_HOME|XDG_(PICTURES|VIDEOS)_DIR|__EGL_VENDOR_LIBRARY_FILENAMES|VK_DRIVER_FILES|QTWEBENGINE_DICTIONARIES_PATH|PIPEWIRE_(REMOTE|RUNTIME_DIR|CONFIG_DIR|STATE_DIR)|PULSE_(SERVER|RUNTIME_PATH)|WIREPLUMBER_CONFIG_DIR|ISLA_SWITCH_COMMAND)=' |
    sed -z "s|^QML_IMPORT_PATH=|&${ISLA_SANDBOX_TEXTS:+$ISLA_SANDBOX_TEXTS:}|"
}

# The sandbox environment, NUL separated, on stdout.
write_env() {
  local k dir=$sandbox
  kept_service_env
  [ -z "${ISLA_SANDBOX_DICTIONARIES:-}" ] ||
    printf '%s\0' "QTWEBENGINE_DICTIONARIES_PATH=$ISLA_SANDBOX_DICTIONARIES"
  # The System glance's sampler never reads the host's GPU (NVML) here:
  # its GPU tile hides, as on a host without one. The VPN (its link
  # monitor too), brightness and keyring (the Wallhaven and Steam API keys)
  # drive fakes (fakes/), never the desk's tunnel, monitors or secrets. The
  # caller's ISLA_* and --env come after and win: ISLA_SYSTEM_GPU=1 shows
  # the GPU (with ISLA_SYSTEM_FAKE=1, the fake one). The camera watch looks
  # at the sandbox's stand-in devices (fakes/inuse.sh), never the host's.
  printf '%s\0' "ISLA_SYSTEM_GPU=0" "ISLA_NORDVPN=$fakes_dir/fake-nordvpn.sh" "ISLA_NORDVPN_IP=$fakes_dir/fake-nordvpn.sh" \
    "ISLA_PRITUNL=$fakes_dir/fake-pritunl.sh" "ISLA_DDCUTIL=$fakes_dir/fake-ddcutil.sh" "ISLA_FAKE_MONITOR_LEVELS=4:72 6:64" "ISLA_FAKE_DDCUTIL_DELAY=0.1" \
    "ISLA_SYSTEM_VIDEO_DIR=$dir/cameras" "ISLA_SECRET_TOOL=$fakes_dir/fake-secret-tool.sh"
  # The Workshop's Get and "Open the Workshop in Steam" run the fake
  # xdg-open (tools/open/fake-xdg-open.sh), which only logs its arguments to
  # $DIR/fakes/xdg-open.log: nothing opens Steam or a browser.
  printf '%s\0' "ISLA_XDG_OPEN=$fakes_dir/fake-xdg-open.sh"
  # Shots and recordings (Capture, Annotate's Done, the recorder)
  # land in the sandbox's own folders, never the shared $HOME's; --env
  # comes after and may point them elsewhere.
  printf '%s\0' "XDG_PICTURES_DIR=$dir/pictures" "XDG_VIDEOS_DIR=$dir/videos"
  # The NixOS card's Switch runs the fake switch (fakes/switch_run.py),
  # never the host's: the live service's command is dropped above, and
  # switch.sh refuses any command outside the sandbox's directory.
  printf '%s\0' "ISLA_SWITCH_COMMAND=$dir/fake-switch"
  # The screen recorder records with the fake (fakes/fake-gsr.sh, an
  # ffmpeg test pattern; the namespace has no KMS capture to give
  # gpu-screen-recorder). `--env ISLA_GSR=` tries the real recorder. It
  # encodes on the iGPU with the package's iHD driver (default.nix).
  printf '%s\0' "ISLA_GSR=$fakes_dir/fake-gsr.sh" "ISLA_FAKE_GSR_FFMPEG=$(command -v ffmpeg)" \
    "ISLA_FAKE_GSR_LIBVA=${ISLA_SANDBOX_LIBVA:-}"
  # Tailscale reads the fake tailscaled (fakes/tailscaled.py), Wallhaven
  # the fake site (fakes/wallhaven.py), the Workshop and Settings > Games
  # the fake Steam (fakes/steam/: its Web API and previews, its library
  # tree under $DIR, the running games fixture) with the fakes; without
  # them isla-system finds no socket, Steam root or fixture inside the
  # sandbox and never falls back to the host's tailscaled, wallhaven.cc,
  # Steam, Steam folder or processes.
  [ "$start_with_fakes" = 0 ] ||
    printf '%s\0' "ISLA_TAILSCALE_SOCKET=$dir/r/tailscaled.sock" "ISLA_WALLHAVEN_SOCKET=$dir/r/wallhaven.sock" \
      "ISLA_STEAM_SOCKET=$dir/r/steam.sock" "ISLA_STEAM_ROOT=$dir/steam" \
      "ISLA_GAMES_RUNNING=$dir/games-running.json"
  # Isla Files' Google Drive runs the fake rclone (tools/drive/, through
  # $DIR/fake-rclone): two fake accounts in $DIR/drive, seeded at start,
  # never the host's rclone.conf or Google. Before the caller's ISLA_*.
  printf '%s\0' "ISLA_RCLONE=$dir/fake-rclone" "ISLA_FAKE_DRIVE=$dir/drive"
  # Packed backups run the real restic on local repositories in
  # $DIR/restic (never the account's Drive), with the test password in
  # $DIR/restic-password; FUSE cannot mount in the namespace, so the
  # core restores the latest snapshots where it would mount
  # (ISLA_RESTIC_MOUNT_FAKE; docs/sandbox.md, "Google Drive").
  printf '%s\0' "ISLA_RESTIC=$(resolve restic)" "ISLA_RESTIC_LOCAL=$dir/restic" \
    "ISLA_RESTIC_PASSWORD_FILE=$dir/restic-password" "ISLA_RESTIC_MOUNT_FAKE=1"
  while IFS= read -r -d '' k; do
    if [[ $k == ISLA_* && $k != ISLA_SANDBOX* && $k != ISLA_QS=* ]]; then
      printf '%s\0' "$k"
    fi
  done < <(env -0)
  [ ${#start_extra[@]} -eq 0 ] || printf '%s\0' "${start_extra[@]}"
  # Mail never reaches a real mailbox from the sandbox: the helper answers
  # from its fixture (ISLA_MAIL_FAKE=1) unless --with-real-mail.
  [ "$start_real_mail" = 1 ] || printf '%s\0' "ISLA_MAIL_FAKE=1"
  # libdbus, sd-bus, GDBus, Qt D-Bus and zbus take the system bus from
  # this variable: the fakes' bus, or without them a dead socket, so
  # nothing the sandbox runs (Quickshell's PowerProfiles, UPower and BlueZ,
  # isla-system's session actions and holds) finds a system bus. In the
  # namespace /run/dbus leads to the same place, for whatever ignores or
  # drops the variable. With the fakes, isla-system's polkit agent runs the
  # fake helper they wrote.
  if [ "$start_with_fakes" = 1 ]; then
    printf '%s\0' "DBUS_SYSTEM_BUS_ADDRESS=unix:path=$dir/r/system_bus_socket" "ISLA_POLKIT_HELPER=$dir/polkit-helper"
  else
    printf '%s\0' "DBUS_SYSTEM_BUS_ADDRESS=unix:path=$dir/r/no_system_bus"
  fi
  [ "$start_with_audio" = 0 ] ||
    printf '%s\0' "PIPEWIRE_CONFIG_DIR=$dir/audio/pipewire" "WIREPLUMBER_CONFIG_DIR=$dir/audio/wireplumber"
  printf '%s\0' \
    "XDG_RUNTIME_DIR=$dir/r" \
    "DBUS_SESSION_BUS_ADDRESS=unix:path=$dir/r/bus" \
    "XDG_CONFIG_HOME=$dir/config" \
    "XDG_STATE_HOME=$dir/state" \
    "XDG_CACHE_HOME=$dir/cache" \
    "XDG_DATA_HOME=$dir/data" \
    "XDG_CURRENT_DESKTOP=Hyprland" \
    "XDG_SESSION_TYPE=wayland" \
    "ISLA_SANDBOX_OWNED=$dir"
}
