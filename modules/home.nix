# Isla under Home Manager: the island shell (Quickshell QML in ../shell) as a
# user service, the apps it replaces (Spotify, Slack, WhatsApp) and their
# links, Isla Files as the file manager and file picker, the Isla icon
# theme, and its Hyprland binds (./hyprland.conf).
#
# Written for a Hyprland session with Noctalia (programs.noctalia): Isla
# replaces Noctalia's bar, its notification daemon and most of its OSDs,
# and takes its palette from a Noctalia template, or with palette.enable
# writes the palette, light and dark and the app templates itself.
#
# flake.nix applies `self` (lib.modules.importApply): Quickshell, the web
# views' dictionaries and the sandbox come from the flake's own packages,
# built on Isla's pinned Qt (nixpkgs-isla), never on the consumer's nixpkgs.
{ self }:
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
  islaPackages = self.packages.${pkgs.stdenv.hostPlatform.system};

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
  # ~/Pictures/Screenshots, and the island shows it with Annotate (Isla's
  # own toolbar over the shot), Edit (satty, to crop) and Folder buttons;
  # a click on it opens the image.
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
        --action=default=Open --action=annotate=Annotate --action=edit=Edit --action=folder=Folder \
        --wait "Screenshot captured" "Copied, and saved to Pictures/Screenshots") || exit 0
      case "$action" in
        default) xdg-open "$file" ;;
        annotate) ${quickshellWebEngine}/bin/qs -c isla ipc call isla-annotate file "$file" ;;
        edit) satty --filename "$file" --output-filename "$file" --copy-command wl-copy --early-exit ;;
        folder) xdg-open "$dir" ;;
      esac
    '';
  };

  # Quickshell with QtWebEngine, the island's runtime.
  quickshellWebEngine = islaPackages.quickshell-webengine;

  # Links for the apps the island replaces (Spotify, Slack, WhatsApp,
  # Discord, Telegram). Their isla-* desktop entries run `isla-open <app>
  # [link]`: a scheme link (spotify:, slack://, whatsapp://, discord://,
  # tg://) opens in the island's view, which opens on its own when the link names nothing it
  # can show, as the desktop app would. `isla-open browser [url]...` is the
  # default web browser: links those apps own (open.spotify.com, Slack
  # workspace links, wa.me and WhatsApp Web, Discord channels and invites,
  # t.me) go to the island the same way; everything else, and whatever the
  # island turns down or cannot take (Quickshell is not running, Spotify
  # is signed out), goes to Chrome. ISLA_QS points the IPC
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
        spotify | slack | whatsapp | discord | telegram)
          case "$app" in
            spotify) call=openSpotifyUri show=openSpotify ;;
            slack) call=openSlackUrl show=openSlack ;;
            whatsapp) call=openWhatsAppUrl show=openWhatsApp ;;
            discord) call=openDiscordUrl show=openDiscord ;;
            telegram) call=openTelegramUrl show=openTelegram ;;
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
              https://discord.com/channels/* | https://discord.gg/* | https://discord.com/invite/*) call=openDiscordUrl ;;
              https://t.me/* | https://telegram.me/*) call=openTelegramUrl ;;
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
          echo "usage: isla-open spotify|slack|whatsapp|discord|telegram [link] | isla-open browser [url]..." >&2
          exit 2
          ;;
      esac
    '';
  };

  # Demo mode from a terminal, for screen recordings (docs/demo.md):
  # `isla-demo on|off|toggle|status`, and `isla-demo notify KIND` for a
  # fake notification (slack, whatsapp, discord, telegram, calendar or generic). ISLA_QS
  # points it at another Quickshell, e.g. isla-sandbox's.
  islaDemo = pkgs.writeShellApplication {
    name = "isla-demo";
    text = ''
      read -ra qs <<<"''${ISLA_QS:-${quickshellWebEngine}/bin/qs -c isla}"
      case "''${1:-}" in
        on | off | toggle | status) exec "''${qs[@]}" ipc call isla demo "$1" ;;
        notify) exec "''${qs[@]}" ipc call isla demoNotify "''${2:-generic}" ;;
        *)
          echo "usage: isla-demo on|off|toggle|status | isla-demo notify slack|whatsapp|discord|telegram|calendar|generic" >&2
          exit 2
          ;;
      esac
    '';
  };

  # The screen share picker xdg-desktop-portal-hyprland runs for each
  # ScreenCast session (./share-picker.sh): the island's own picker over
  # IPC, hyprland-share-picker when the island is not running, and slurp
  # for a region. One answer serves the next 8 seconds of sessions, as
  # QtWebEngine opens three per share.
  sharePicker = pkgs.writeShellApplication {
    name = "isla-share-picker";
    runtimeInputs = [
      pkgs.xdg-desktop-portal-hyprland
      pkgs.slurp
      pkgs.coreutils
      pkgs.gnugrep
    ];
    runtimeEnv.ISLA_QS_DEFAULT = "${quickshellWebEngine}/bin/qs -c isla";
    text = builtins.readFile ./share-picker.sh;
  };

  # Isla's app icons, the GTK icon theme under Hyprland, so the island, the
  # Noctalia switcher and GTK apps all draw the same ones.
  islaIcons = pkgs.callPackage ../icons { style = cfg.iconStyle; };
  # The core of Isla Files (../shell/apps/files): listing, file operations,
  # thumbnails, search, printing and scanning, spoken to over stdio.
  islaFiles = pkgs.callPackage ../packages/isla-files { };
  # The calendar helper (../shell/apps/calendar): Google Calendar with the
  # access tokens of GNOME Online Accounts, spoken to over stdio.
  islaCalendar = pkgs.callPackage ../packages/isla-calendar { };
  # The Paseo helper (../shell/services/paseo): the Paseo daemon's agents
  # and prompts over its WebSocket, spoken to over stdio.
  islaPaseo = pkgs.callPackage ../packages/isla-paseo { };
  # The system helper (../shell/services/core/IslaSystem.qml): the BlueZ
  # pairing agent, BlueZ's default one when bluetooth.defaultAgent is on,
  # else a plain agent (packages/isla-system/PROTOCOL.md, "Registration"),
  # the polkit agent with polkit.enable ("Polkit"), and the System glance's
  # sampler, which runs only while the glance shows.
  islaSystem = pkgs.callPackage ../packages/isla-system { };
  # Isla's C++ QML modules outside Quickshell (Isla.Graph, the System
  # glance's graphs), on the shell's QML import path (packages/isla-native
  # says why they are not built into Quickshell).
  islaNative = islaPackages.isla-native;
  # Qt's image plugins beyond qtbase's (WebP, TIFF, ...) for the wallpaper
  # layer, on the service's QT_PLUGIN_PATH.
  islaImageFormats = islaPackages.qtimageformats;
  # The calendar signs in through GNOME Online Accounts (goa-daemon) and
  # its Online Accounts panel. A GNOME system already has both; elsewhere
  # (Hyprland) Isla brings them, the panel alone of gnome-control-center
  # and nothing of evolution-data-server.
  hasGoa = osConfig != null && (osConfig.services.gnome.gnome-online-accounts.enable or false);
  hasGnome = osConfig != null && (osConfig.services.desktopManager.gnome.enable or false);
  # Spell checking dictionaries for the web views (Slack, WhatsApp).
  webDictionaries = islaPackages.web-dictionaries;
  # Headless Hyprland harness for testing Isla away from the live session.
  islaSandbox = islaPackages.isla-sandbox;
  # Isla's GTK keys and borders again, after a switch reset gtk-theme (the
  # islaPaletteReapply activation step; Noctalia's `started` hook while it
  # runs). A no-op when the island is not running; `timeout` keeps a hung
  # island from stalling a switch.
  paletteReapply = pkgs.writeShellScript "isla-palette-reapply" ''
    ${pkgs.coreutils}/bin/timeout 5 ${quickshellWebEngine}/bin/qs -c isla ipc call isla-theme reapply >/dev/null 2>&1 || true
  '';
  # Text from a region (../shell/services/tools/ScreenText.qml): tesseract
  # with English and Portuguese only, not every language nixpkgs carries.
  ocr = pkgs.tesseract.override {
    enableLanguages = [
      "eng"
      "por"
    ];
  };
in
{
  # The clipboard history's watchers and the clipboardPersist option; the
  # lock screen and idle behind modules.isla.lock.enable.
  imports = [
    ./clipboard.nix
    (lib.modules.importApply ./lock { inherit self shell; })
  ];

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
    palette.enable = lib.mkEnableOption ''
      Isla's palette writer: Isla owns light and dark (Super+Shift+T) and the
      palette, and writes colors.json, ~/.config/hypr/isla-colors.conf, GTK's
      dconf keys and the app templates. Off while Noctalia writes them: two
      writers must never run at once, so this also makes Isla the only one,
      forcing off every Noctalia template (colors.json and the host's border
      template, whose post hook runs `hyprctl reload`), every Noctalia hook
      of the host's (its GTK theme sync; `started` re-applies Isla's palette
      instead) and Noctalia's color-scheme sync; Noctalia's own mode follows
      Isla's (its lock screen). One prerequisite stays on the host:
      its hyprland.conf must `source = ~/.config/hypr/isla-colors.conf`
      instead of noctalia-colors.conf, so the borders survive a Hyprland
      restart. Templates turned on in Noctalia's own Settings window land in
      its settings.toml, outside Nix: turn them off there'';
    wallpaper.enable = lib.mkEnableOption ''
      Isla's wallpaper: a background layer per output, the Wallpaper page
      (Super+Shift+W) and, with the palette writer on its Wallpaper source,
      the palette following it. Off while Noctalia draws the wallpaper; this
      also turns Noctalia's off, so two layers never draw at once'';
    bluetooth.defaultAgent = lib.mkEnableOption ''
      Isla's pairing agent as BlueZ's default (ISLA_BT_DEFAULT_AGENT=1):
      incoming pairings and service authorizations ask the island. Off
      while Noctalia holds the default agent: bluetoothd takes one'';
    polkit.enable = lib.mkEnableOption ''
      Isla's polkit authentication agent: isla-system registers it for the
      display session and the island asks for the password in a dialog
      centred over the dimmed desktop. Off while Noctalia's agent answers:
      polkit takes one agent per session, so this also turns Noctalia's off
      (`shell.polkit_agent`)'';
  };

  config = lib.mkIf cfg.enable {
    # Noctalia's `started` hook re-applied Isla's palette after a switch
    # reset gtk-theme (the host's GTK module, in dconfSettings). Without
    # Noctalia the switch does it: a no-op when the island is not running.
    home.activation.islaPaletteReapply = lib.mkIf cfg.palette.enable (
      lib.hm.dag.entryAfter [ "dconfSettings" ] ''
        run ${paletteReapply}
      ''
    );

    home.packages = [
      screenshot
      islaSandbox
      islaOpen
      islaDemo
    ]
    # The GTK 3 themes the palette writer switches between.
    ++ lib.optional cfg.palette.enable pkgs.adw-gtk3
    ++ [
      # The base the Isla icon theme inherits (gtk.iconTheme below).
      pkgs.adwaita-icon-theme
      # nm-connection-editor, the Network page's More settings: the binary
      # alone, so the package's nm-applet autostart entry never lands.
      (pkgs.writeShellScriptBin "nm-connection-editor" ''exec ${pkgs.networkmanagerapplet}/bin/nm-connection-editor "$@"'')
    ]
    # goa-daemon and its OAuth2 handler, whose desktop entry takes the
    # Google sign-in's redirect back from the browser.
    ++ lib.optional (!hasGoa) pkgs.gnome-online-accounts
    # The Online Accounts panel the calendar's connect card opens.
    ++ lib.optional (!hasGnome) pkgs.gnome-control-center;

    xdg = {
      # The island's Spotify, Slack, WhatsApp, Discord and Telegram for the
      # rest of the desktop: other launchers list them, and their links open in the
      # island (isla-open). The island's own launcher skips isla-* entries,
      # it lists these apps already.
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
        isla-discord = {
          name = "Discord";
          genericName = "Chat";
          exec = "${lib.getExe islaOpen} discord %u";
          icon = "discord";
          categories = [
            "Network"
            "InstantMessaging"
          ];
          mimeType = [ "x-scheme-handler/discord" ];
        };
        isla-telegram = {
          name = "Telegram";
          genericName = "Messenger";
          exec = "${lib.getExe islaOpen} telegram %u";
          icon = "telegram";
          categories = [
            "Network"
            "InstantMessaging"
          ];
          mimeType = [ "x-scheme-handler/tg" ];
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
        "x-scheme-handler/discord" = "isla-discord.desktop";
        "x-scheme-handler/tg" = "isla-telegram.desktop";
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

      # goa-daemon is D-Bus activated on the session bus; without GNOME
      # nothing else installs its service file. The keyring that keeps its
      # credentials is the host's (services.gnome.gnome-keyring).
      dataFile."dbus-1/services/org.gnome.OnlineAccounts.service" = lib.mkIf (!hasGoa) {
        source = "${pkgs.gnome-online-accounts}/share/dbus-1/services/org.gnome.OnlineAccounts.service";
      };
    };

    programs.noctalia.settings = {
      # Same palette for the island (../shell), as JSON it watches live,
      # until Isla writes it itself (palette.enable). Then Noctalia renders
      # no template and no hook of the host's: its border template (with
      # its `hyprctl reload`) and GTK theme sync would be a second writer.
      # `started` re-applies Isla's palette instead, since a switch resets
      # gtk-theme (the host's GTK module) and Noctalia starts after it; it
      # does nothing when the island is not running. Nor does Noctalia
      # write color-scheme (Noctalia from 5.3; 5.2 warns about the key and
      # writes the same value Isla tells it with theme-mode-set).
      theme.templates.user =
        if cfg.palette.enable then
          lib.mkForce { }
        else
          {
            isla_colors = {
              input_path = "${./isla-colors.json}";
              output_path = "$XDG_CONFIG_HOME/isla/colors.json";
            };
          };
      hooks = lib.mkIf cfg.palette.enable (lib.mkForce { started = "${paletteReapply}"; });
      theme.sync_color_scheme = lib.mkIf cfg.palette.enable false;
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
      # Isla draws the wallpaper itself (wallpaper.enable).
      wallpaper.enabled = lib.mkIf cfg.wallpaper.enable false;
      # Isla answers polkit itself (polkit.enable): one agent per session.
      shell.polkit_agent = lib.mkIf cfg.polkit.enable (lib.mkForce false);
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
    # Files starts isla-files, the calendar isla-calendar (which opens
    # the Online Accounts panel from the user's profile, on PATH below)
    # and the agents isla-paseo (which reaches paseo-desktop, there too);
    # the Bluetooth page pairs through isla-system; the Sound page moves
    # an app to another output with pw-metadata; night light runs
    # hyprsunset while the screen is warm, under util-linux's setpriv so it
    # dies with the island, and brightness runs ddcutil (the system side's
    # `modules.isla.ddc` gives it i2c); the System glance draws its graphs
    # with Isla.Graph, from QML_IMPORT_PATH. The launcher's modes read and
    # copy the clipboard (cliphist, wl-copy), calculate with qalc inside
    # bubblewrap (calc.js) and read the emoji names from ISLA_EMOJI_TEST; the palette
    # writer (palette.enable) runs matugen and dconf.
    # The screen tools (services/tools) pick a color with hyprpicker and
    # read a region's text with grimblast (the screenshot's selection)
    # and tesseract, its English and Portuguese data only. The Wallhaven
    # page's searches and downloads run curl from isla-system, and its API
    # key goes to the keyring through libsecret's secret-tool.
    # The screen recorder (services/recorder/record.sh) runs
    # gpu-screen-recorder in a unit of its own (systemd-run, from the system
    # profile), picks a region with slurp and keeps its state with jq and
    # util-linux's flock; the system side's `modules.isla.recorder` lets it
    # capture without a prompt.
    # ISLA_CHROME_MAJOR is the installed Chrome's major version, which the
    # Slack view reports: Slack warns that QtWebEngine's older Chromium will
    # stop being supported. The web views spell check with the dictionaries
    # under QTWEBENGINE_DICTIONARIES_PATH.
    systemd.user.services.quickshell.Service.Environment = [
      "PATH=${
        lib.makeBinPath (
          [
            pkgs.python3
            pkgs.libnotify
            pkgs.pipewire
            pkgs.hyprsunset
            pkgs.util-linux
            pkgs.ddcutil
            islaFiles
            islaCalendar
            islaPaseo
            islaSystem
            pkgs.cliphist
            pkgs.wl-clipboard
            pkgs.libqalculate
            pkgs.bubblewrap
            pkgs.hyprpicker
            pkgs.grimblast
            ocr
            pkgs.curl
            pkgs.libsecret
            pkgs.gpu-screen-recorder
            pkgs.slurp
            pkgs.jq
          ]
          ++ lib.optionals cfg.palette.enable [
            pkgs.matugen
            pkgs.dconf
          ]
        )
      }:/etc/profiles/per-user/${config.home.username}/bin:/run/current-system/sw/bin"
      "ISLA_CHROME_MAJOR=${lib.versions.major pkgs.google-chrome.version}"
      "QTWEBENGINE_DICTIONARIES_PATH=${webDictionaries}/share/qtwebengine_dictionaries"
      "QML_IMPORT_PATH=${islaNative}/${pkgs.qt6.qtbase.qtQmlPrefix}"
      "QT_PLUGIN_PATH=${islaImageFormats}/${pkgs.qt6.qtbase.qtPluginPrefix}"
      "ISLA_EMOJI_TEST=${pkgs.unicode-emoji}/share/unicode/emoji/emoji-test.txt"
      # The Settings app's Keyboard: the layouts' names.
      "ISLA_XKB_RULES=${pkgs.xkeyboard_config}/share/X11/xkb/rules/evdev.lst"
    ]
    ++ lib.optional cfg.palette.enable "ISLA_PALETTE_WRITER=1"
    ++ lib.optional cfg.wallpaper.enable "ISLA_WALLPAPER=1"
    ++ lib.optional cfg.bluetooth.defaultAgent "ISLA_BT_DEFAULT_AGENT=1"
    # Clipboard and privacy shows whether the Nix option keeps copies.
    ++ lib.optional cfg.clipboardPersist "ISLA_CLIP_PERSIST=1"
    ++ lib.optional cfg.polkit.enable "ISLA_POLKIT=1"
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

    # Isla's revision for the Settings app's About (facts.sh reads it): a
    # file, not the service's environment, so a commit that leaves the
    # QML alone never restarts the island.
    xdg.dataFile."isla/rev".text = "${self.shortRev or self.dirtyShortRev or "unknown"}\n";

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
    # With the palette writer, Super+Shift+T is Isla's light and dark toggle;
    # with the wallpaper, Super+Shift+W its page (replacing Noctalia's binds).
    wayland.windowManager.hyprland.extraConfig = lib.mkAfter (
      builtins.readFile ./hyprland.conf
      + lib.optionalString cfg.palette.enable ''
        # Light and dark through Isla's palette writer (isla-theme IPC).
        unbind = $mainMod SHIFT, T
        bind = $mainMod SHIFT, T, exec, qs -c isla ipc call isla-theme toggle
      ''
      + lib.optionalString cfg.wallpaper.enable ''
        # The Wallpaper page (replacing the host's Noctalia wallpaper panel).
        unbind = $mainMod SHIFT, W
        bind = $mainMod SHIFT, W, exec, qs -c isla ipc call isla-wallpaper open
      ''
    );
  };
}
