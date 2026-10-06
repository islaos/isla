# Isla under Home Manager: the island shell (Quickshell QML in ../shell) as a
# user service, the apps it replaces (Spotify, Slack, WhatsApp) and their
# links, Isla Files as the file manager and file picker, the Isla icon
# theme, and its Hyprland binds (./hyprland.conf).
#
# Written for a Hyprland session with Noctalia (programs.noctalia): Isla
# replaces Noctalia's bar, its notification daemon and most of its OSDs,
# and takes its palette from a Noctalia template.
{
  config,
  lib,
  pkgs,
  # Null in a standalone Home Manager profile.
  osConfig ? null,
  ...
}:
let
  cfg = config.modules.isla;

  # Hosts whose display driver is NVIDIA's.
  nvidia = osConfig != null && lib.elem "nvidia" (osConfig.services.xserver.videoDrivers or [ ]);

  # Named `isla`, the name the QML had in its first home, so the store path
  # (and with it the service's restart trigger) depends on the QML alone.
  shell = builtins.path {
    path = ../shell;
    name = "isla";
  };

  # GNOME-style screenshots: the screen freezes, a drag picks a region or a
  # click picks a window (`area`), the shot is copied and saved to
  # ~/Pictures/Screenshots, and the island shows it with Edit (satty, to
  # annotate and crop) and Folder buttons; a click on it opens the image.
  # Mode: area (default), output (the monitor under the cursor), active.
  screenshot = pkgs.writeShellApplication {
    name = "isla-screenshot";
    runtimeInputs = [
      pkgs.grimblast
      pkgs.satty
      pkgs.libnotify
      pkgs.wl-clipboard
      pkgs.xdg-utils
      pkgs.coreutils
    ];
    text = ''
      mode=''${1:-area}
      dir="''${XDG_PICTURES_DIR:-$HOME/Pictures}/Screenshots"
      mkdir -p "$dir"
      file="$dir/Screenshot from $(date '+%Y-%m-%d %H-%M-%S').png"
      freeze=()
      [ "$mode" = area ] && freeze=(--freeze)
      grimblast "''${freeze[@]}" copysave "$mode" "$file" >/dev/null || exit 0
      action=$(notify-send --app-name=Screenshot --icon="$file" \
        --hint="string:image-path:$file" \
        --action=default=Open --action=edit=Edit --action=folder=Folder \
        --wait "Screenshot captured" "Copied, and saved to Pictures/Screenshots") || exit 0
      case "$action" in
        default) xdg-open "$file" ;;
        edit) satty --filename "$file" --output-filename "$file" --copy-command wl-copy --early-exit ;;
        folder) xdg-open "$dir" ;;
      esac
    '';
  };

  quickshellWebEngine = pkgs.callPackage ../packages/quickshell-webengine { };

  # Links for the apps the island replaces (Spotify, Slack, WhatsApp).
  # Their isla-* desktop entries run `isla-open <app> [link]`: a scheme link
  # (spotify:, slack://, whatsapp://) opens in the island's view, which
  # opens on its own when the link names nothing it can show, as the
  # desktop app would. `isla-open browser [url]...` is the default web
  # browser: links those apps own (open.spotify.com, Slack workspace links,
  # wa.me and WhatsApp Web) go to the island the same way; everything else,
  # and whatever the island turns down or cannot take (Quickshell is not
  # running, Spotify is signed out), goes to Chrome. ISLA_QS points the IPC
  # at another Quickshell, e.g. isla-sandbox's.
  islaOpen = pkgs.writeShellApplication {
    name = "isla-open";
    text = ''
      read -ra qs <<<"''${ISLA_QS:-${quickshellWebEngine}/bin/qs -c isla}"
      # The island's answer to an IPC call, empty when it is not there.
      ipc() { "''${qs[@]}" ipc call isla "$@" 2>/dev/null || true; }
      opened() { case "$1" in playing | opened) return 0 ;; esac; return 1; }

      app=''${1:-browser}
      [ "$#" -gt 0 ] && shift
      case "$app" in
        spotify | slack | whatsapp)
          case "$app" in
            spotify) call=openSpotifyUri show=openSpotify ;;
            slack) call=openSlackUrl show=openSlack ;;
            whatsapp) call=openWhatsAppUrl show=openWhatsApp ;;
          esac
          if [ -z "''${1:-}" ] || ! opened "$(ipc "$call" "$1")"; then
            ipc "$show" >/dev/null
          fi
          ;;
        browser)
          rest=()
          for url in "$@"; do
            call=""
            case "$url" in
              http://open.spotify.com/* | https://open.spotify.com/*) call=openSpotifyUri ;;
              https://slack.com/* | https://*.slack.com/*) call=openSlackUrl ;;
              http://wa.me/* | https://wa.me/* | https://www.wa.me/* | https://api.whatsapp.com/send* | https://web.whatsapp.com | https://web.whatsapp.com/* | https://chat.whatsapp.com/*) call=openWhatsAppUrl ;;
            esac
            if [ -z "$call" ] || ! opened "$(ipc "$call" "$url")"; then
              rest+=("$url")
            fi
          done
          if [ "$#" -eq 0 ] || [ "''${#rest[@]}" -gt 0 ]; then
            exec google-chrome-stable "''${rest[@]}"
          fi
          ;;
        *)
          echo "usage: isla-open spotify|slack|whatsapp [link] | isla-open browser [url]..." >&2
          exit 2
          ;;
      esac
    '';
  };

  # The screen share picker xdg-desktop-portal-hyprland runs for each
  # ScreenCast session: hyprland-share-picker, asked once per share.
  # QtWebEngine (the island's Slack) opens three sessions for one
  # getDisplayMedia, two for the source lists it builds and one for the
  # capture, so the picker would come up three times; the first answer,
  # cancel included, is given again to whatever asks in the next seconds.
  # Any other app's share starts with a fresh picker.
  sharePicker = pkgs.writeShellApplication {
    name = "isla-share-picker";
    runtimeInputs = [
      pkgs.xdg-desktop-portal-hyprland
      pkgs.coreutils
      pkgs.gnugrep
    ];
    text = ''
      last="''${XDG_RUNTIME_DIR:-/tmp}/isla-share-picker"
      if [ -f "$last" ] && [ $(($(date +%s) - $(stat -c %Y "$last"))) -lt 8 ]; then
        cat "$last"
        exit 0
      fi
      out=$(hyprland-share-picker "$@") || true
      # xdph reads the selection up to the newline.
      grep -o '\[SELECTION\].*' <<<"$out" | tail -n 1 >"$last" || true
      cat "$last"
    '';
  };

  # Isla's app icons, the GTK icon theme under Hyprland, so the island, the
  # Noctalia switcher and GTK apps all draw the same ones.
  islaIcons = pkgs.callPackage ../icons { style = cfg.iconStyle; };
  # The core of Isla Files (../shell/apps/files): listing, file operations,
  # thumbnails, search, printing and scanning, spoken to over stdio.
  islaFiles = pkgs.callPackage ../packages/isla-files { };
  # Spell checking dictionaries for the web views (Slack, WhatsApp).
  webDictionaries = pkgs.callPackage ../packages/web-dictionaries { };
  # Headless Hyprland harness for testing Isla away from the live session.
  islaSandbox = pkgs.callPackage ../sandbox { };
in
{
  options.modules.isla = {
    enable = lib.mkEnableOption "Isla, the island shell for Hyprland";
    iconStyle = lib.mkOption {
      type = lib.types.enum [
        "tile"
        "mono"
        "color"
      ];
      default = "tile";
      description = ''
        How the Isla icon theme draws apps: brand marks on a black tile,
        white glyphs with no tile, or full-color marks on a light tile.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages = [
      screenshot
      islaSandbox
      islaOpen
      # The base the Isla icon theme inherits (gtk.iconTheme below).
      pkgs.adwaita-icon-theme
    ];

    xdg = {
      # The island's Spotify, Slack and WhatsApp for the rest of the desktop:
      # other launchers list them, and their links open in the island
      # (isla-open). The island's own launcher skips isla-* entries, it lists
      # these apps already.
      desktopEntries = {
        isla-spotify = {
          name = "Spotify";
          genericName = "Music Player";
          exec = "${lib.getExe islaOpen} spotify %u";
          icon = "spotify";
          categories = [
            "Audio"
            "Music"
            "Player"
            "AudioVideo"
          ];
          mimeType = [ "x-scheme-handler/spotify" ];
        };
        isla-slack = {
          name = "Slack";
          genericName = "Team Chat";
          exec = "${lib.getExe islaOpen} slack %u";
          icon = "slack";
          categories = [
            "Network"
            "InstantMessaging"
          ];
          mimeType = [ "x-scheme-handler/slack" ];
        };
        isla-whatsapp = {
          name = "WhatsApp";
          genericName = "Messenger";
          exec = "${lib.getExe islaOpen} whatsapp %u";
          icon = "whatsapp";
          categories = [
            "Network"
            "InstantMessaging"
          ];
          mimeType = [ "x-scheme-handler/whatsapp" ];
        };
        # The default web browser: Chrome, but for the links above.
        isla-browser = {
          name = "Chrome (Isla links)";
          exec = "${lib.getExe islaOpen} browser %U";
          icon = "google-chrome";
          noDisplay = true;
          mimeType = [
            "x-scheme-handler/http"
            "x-scheme-handler/https"
          ];
        };
      };

      # Ahead of the apps the island replaces, and of Chrome for web links,
      # which isla-browser falls back to. Folders (xdg-open, Chrome's
      # Downloads, Noctalia) open in Isla Files, whose entry comes with its
      # package (xdg.portal below).
      mimeApps.defaultApplications = {
        "x-scheme-handler/spotify" = "isla-spotify.desktop";
        "x-scheme-handler/slack" = "isla-slack.desktop";
        "x-scheme-handler/whatsapp" = "isla-whatsapp.desktop";
        "x-scheme-handler/http" = lib.mkBefore [ "isla-browser.desktop" ];
        "x-scheme-handler/https" = lib.mkBefore [ "isla-browser.desktop" ];
        "inode/directory" = "isla-files.desktop";
        "x-directory/normal" = "isla-files.desktop";
      };

      # Isla Files is the file manager and every app's file dialog. Its core
      # owns org.freedesktop.FileManager1 ("Show in folder") and the portal
      # FileChooser backend `isla` while the island runs; the package's D-Bus
      # activation files wake the island when either is called first. The
      # rest of the portal interfaces stay with Hyprland's and GTK's.
      # x-d-p reads portals and this file at start: changes need a relogin
      # (or `systemctl --user restart xdg-desktop-portal`).
      portal = {
        extraPortals = [ islaFiles ];
        config.hyprland = {
          default = [
            "hyprland"
            "gtk"
          ];
          "org.freedesktop.impl.portal.FileChooser" = [ "isla" ];
        };
      };

      # Screen sharing (ScreenCast) goes to Hyprland's portal, which asks
      # through isla-share-picker. xdph reads this at start: after a change,
      # `systemctl --user restart xdg-desktop-portal-hyprland`.
      configFile."hypr/xdph.conf".text = ''
        screencopy {
          custom_picker_binary = ${lib.getExe sharePicker}
        }
      '';
    };

    programs.noctalia.settings = {
      # Same palette for the island (../shell), as JSON it watches live.
      theme.templates.user.isla_colors = {
        input_path = "${./isla-colors.json}";
        output_path = "$XDG_CONFIG_HOME/isla/colors.json";
      };
      # The island replaces the top bar; Noctalia keeps notifications, lock
      # screen, OSDs, wallpaper, control center and theming.
      bar.default.enabled = false;
      # The island shows volume, brightness and track changes itself.
      osd.kinds = {
        volume = false;
        volume_output = false;
        volume_input = false;
        brightness = false;
        media = false;
        # Super+Space layout switches show in the island instead.
        keyboard_layout = false;
        # Status toggles the island already shows through its glyphs and
        # control-center buttons; their popups would be the only ones left
        # outside the island.
        lock_keys = false;
        wifi = false;
        bluetooth = false;
        dnd = false;
        power_profile = false;
        caffeine = false;
        nightlight = false;
        privacy = false;
        keyboard_backlight = false;
      };
      # The island owns org.freedesktop.Notifications (banners, history).
      notification.enable_daemon = false;
    };

    # The island shell: an Apple Dynamic Island style pill at the top center
    # that is the bar, the app launcher, Spotify, WhatsApp and Isla Files.
    # Quickshell QML in ../shell.
    programs.quickshell = {
      enable = true;
      package = quickshellWebEngine;
      configs.isla = shell;
      activeConfig = "isla";
      systemd.enable = true;
    };
    systemd.user.services.quickshell.Unit = {
      PartOf = [ config.wayland.systemd.target ];
      # Restart on switch when the QML changes, like the noctalia unit does.
      X-Restart-Triggers = [ "${shell}" ];
    };
    # The Spotify view runs shell/apps/spotify/setup/spotify_auth.py (OAuth
    # PKCE); the WhatsApp view hands page notifications to notify-send; Isla
    # Files starts isla-files. ISLA_CHROME_MAJOR is the installed Chrome's
    # major version, which the Slack view reports: Slack warns that
    # QtWebEngine's older Chromium will stop being supported. The web views
    # spell check with the dictionaries under QTWEBENGINE_DICTIONARIES_PATH.
    systemd.user.services.quickshell.Service.Environment = [
      "PATH=${
        lib.makeBinPath [
          pkgs.python3
          pkgs.libnotify
          islaFiles
        ]
      }:/etc/profiles/per-user/${config.home.username}/bin:/run/current-system/sw/bin"
      "ISLA_CHROME_MAJOR=${lib.versions.major pkgs.google-chrome.version}"
      "QTWEBENGINE_DICTIONARIES_PATH=${webDictionaries}/share/qtwebengine_dictionaries"
    ]
    # The island and its web views render on the NVIDIA card only, never on
    # the iGPU or a software driver. Qt Quick draws with EGL (glvnd would
    # fall back to Mesa); Chromium, on that driver, renders with Vulkan and
    # takes the first device the loader lists, which can be the iGPU. Only
    # NVIDIA's EGL vendor and Vulkan ICD are visible, so a broken NVIDIA
    # stack shows as an island that fails to draw instead of a silent
    # fallback. isla-sandbox drops both: it renders on the iGPU.
    ++ lib.optionals nvidia [
      "__EGL_VENDOR_LIBRARY_FILENAMES=/run/opengl-driver/share/glvnd/egl_vendor.d/10_nvidia.json"
      "VK_DRIVER_FILES=/run/opengl-driver/share/vulkan/icd.d/nvidia_icd.json"
    ];

    # Spotify Connect device the island's Spotify view plays on, so music
    # does not depend on the official app being open. Logs in once with
    # `spotifyd authenticate --cache-path ~/.cache/spotifyd` (browser OAuth;
    # credentials stay in the cache dir, never here).
    services.spotifyd = {
      enable = true;
      settings.global = {
        device_name = "Isla";
        device_type = "computer";
        backend = "pulseaudio";
        bitrate = 320;
        cache_path = "${config.xdg.cacheHome}/spotifyd";
        use_mpris = true;
        volume_normalisation = true;
      };
    };

    # Isla's icons win for the apps it draws, Adwaita (which the theme
    # inherits) for the rest. Quickshell, the island included, and Noctalia
    # read the GTK theme name; shell/shell.qml also names it, so the island
    # does not depend on the platform theme.
    gtk.iconTheme = lib.mkForce {
      name = "Isla";
      package = islaIcons;
    };

    # The island's binds and window rules, after the host's own config so
    # they land in the same submap as the rest of its binds.
    wayland.windowManager.hyprland.extraConfig = lib.mkAfter (builtins.readFile ./hyprland.conf);
  };
}
