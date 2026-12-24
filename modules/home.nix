# Isla under Home Manager: the island shell (Quickshell QML in ../shell) as a
# user service, the apps it replaces (Spotify, Slack, WhatsApp) and their
# links, Isla Files as the file manager and file picker, the Isla icon
# theme, and its Hyprland binds (./hyprland.lua).
#
# Isla is the whole shell of a Hyprland session: the bar, notifications,
# OSDs, the palette (light and dark and the app templates), the wallpaper,
# the lock screen and the polkit and Bluetooth agents. Each of those has an
# option, on by default, so a host can still turn one off.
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

  # Quickshell with QtWebEngine, the island's runtime.
  quickshellWebEngine = islaPackages.quickshell-webengine;

  # The types Isla Viewer opens (its isla-viewer entry, ahead of any other
  # default): the pictures and videos its sandboxed player decodes.
  viewerTypes = [
    "image/png"
    "image/jpeg"
    "image/webp"
    "image/gif"
    "image/avif"
    "video/mp4"
    "video/webm"
    "video/x-matroska"
    "video/quicktime"
  ];

  # Links for the apps the island replaces (Spotify, Slack, WhatsApp,
  # Discord, Telegram, YouTube Music). Their isla-* desktop entries run `isla-open <app>
  # [link]`: a scheme link (spotify:, slack://, whatsapp://, discord://,
  # tg://) opens in the island's view, which opens on its own when the link names nothing it
  # can show, as the desktop app would. `isla-open browser [url]...` is the
  # default web browser: links those apps own (open.spotify.com, Slack
  # workspace links, wa.me and WhatsApp Web, Discord channels and invites,
  # t.me, music.youtube.com) go to the island the same way; everything else, and whatever the
  # island turns down or cannot take (Quickshell is not running, Spotify
  # is signed out), goes to Chrome. `isla-open viewer <path>` opens a
  # picture or a video in Isla Viewer (the `isla-viewer` IPC target); when
  # the island does not answer `opened` (Quickshell not running, a type
  # it does not take by the name, Isla.Viewer or its player and
  # bubblewrap missing, the session locked) the file goes to Chrome, as
  # the browser's fallback does. A file the player refuses (Landlock
  # missing, damaged, too large) still opens the viewer, which says why.
  # ISLA_QS points the IPC at another Quickshell, e.g. isla-sandbox's.
  islaOpen = pkgs.writeShellApplication {
    name = "isla-open";
    text = ''
      read -ra qs <<<"''${ISLA_QS:-${quickshellWebEngine}/bin/qs -c isla}"
      # The island's answer to an IPC call on a target, empty when it is
      # not there.
      on() { "''${qs[@]}" ipc call "$@" 2>/dev/null || true; }
      ipc() { on isla "$@"; }
      viewer() { on isla-viewer "$@"; }
      ytmusic() { on isla-ytmusic "$@"; }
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
        ytmusic)
          if [ -z "''${1:-}" ] || ! opened "$(ytmusic openUrl "$1")"; then
            ytmusic open >/dev/null
          fi
          ;;
        browser)
          rest=()
          for url in "$@"; do
            target=isla call=""
            case "$url" in
              http://open.spotify.com/* | https://open.spotify.com/*) call=openSpotifyUri ;;
              https://slack.com/* | https://*.slack.com/*) call=openSlackUrl ;;
              http://wa.me/* | https://wa.me/* | https://www.wa.me/* | https://api.whatsapp.com/send* | https://web.whatsapp.com | https://web.whatsapp.com/* | https://chat.whatsapp.com/*) call=openWhatsAppUrl ;;
              https://discord.com/channels/* | https://discord.gg/* | https://discord.com/invite/*) call=openDiscordUrl ;;
              https://t.me/* | https://telegram.me/*) call=openTelegramUrl ;;
              http://music.youtube.com/* | https://music.youtube.com/* | https://m.music.youtube.com/*) target=isla-ytmusic call=openUrl ;;
            esac
            if [ -z "$call" ] || ! opened "$(on "$target" "$call" "$url")"; then
              rest+=("$url")
            fi
          done
          if [ "$#" -eq 0 ] || [ "''${#rest[@]}" -gt 0 ]; then
            exec ${cfg.browser.command} "''${rest[@]}"
          fi
          ;;
        viewer)
          path=''${1:-}
          if [ -z "$path" ]; then
            echo "usage: isla-open viewer <path>" >&2
            exit 2
          fi
          # %f hands a path; a file:// URI is decoded.
          if [[ $path == file://* ]]; then
            path=''${path#file://}
            printf -v path '%b' "''${path//%/\\x}"
          fi
          case "$path" in
            /*) ;;
            *) path="$PWD/$path" ;;
          esac
          if ! opened "$(viewer open "$path")"; then
            exec ${cfg.browser.command} "$path"
          fi
          ;;
        *)
          echo "usage: isla-open spotify|slack|whatsapp|discord|telegram|ytmusic [link] | isla-open browser [url]... | isla-open viewer <path>" >&2
          exit 2
          ;;
      esac
    '';
  };

  # Demo mode from a terminal, for screen recordings (docs/demo/README.md):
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

  # Ctrl+Alt+Backspace (./hyprland.lua): kills the island's whole unit
  # with SIGKILL, which also aborts a core dump still being written, and
  # starts it again. Never asks Quickshell, which may be frozen, and never
  # touches isla-lock.service, so a locked session stays locked.
  islaRestart = pkgs.writeShellApplication {
    name = "isla-restart";
    runtimeInputs = [ pkgs.systemd ];
    text = ''
      systemctl --user kill --signal=SIGKILL quickshell.service || true
      exec systemctl --user restart quickshell.service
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

  # The screenshot keys while the island is down (./shot-fallback.sh):
  # grimblast's area, monitor or window, copied and saved, bound by the
  # service's stop and given back to the island by its start.
  shotFallback = pkgs.writeShellApplication {
    name = "isla-shot-fallback";
    runtimeInputs = [
      pkgs.grimblast
      pkgs.coreutils
    ];
    text = builtins.readFile ./shot-fallback.sh;
  };

  # Isla's app icons, the GTK icon theme under Hyprland, so the island and
  # GTK apps draw the same ones.
  islaIcons = pkgs.callPackage ../icons { style = cfg.iconStyle; };
  # The core of Isla Files (../shell/apps/files): listing, file operations,
  # thumbnails, search, printing and scanning, spoken to over stdio.
  islaFiles = pkgs.callPackage ../packages/isla-files { };
  # The calendar helper (../shell/apps/calendar): Google Calendar with the
  # access tokens of GNOME Online Accounts, spoken to over stdio.
  islaCalendar = pkgs.callPackage ../packages/isla-calendar { };
  # The mail helper (../shell/apps/mail): Gmail over IMAP and SMTP with
  # the access tokens of GNOME Online Accounts, spoken to over stdio.
  islaMail = pkgs.callPackage ../packages/isla-mail { };
  # The system helper (../shell/services/core/IslaSystem.qml): the BlueZ
  # pairing agent, BlueZ's default one when bluetooth.defaultAgent is on,
  # else a plain agent (packages/isla-system/PROTOCOL.md, "Registration"),
  # the polkit agent with polkit.enable ("Polkit"), and the System glance's
  # sampler, which runs only while the glance shows.
  islaSystem = pkgs.callPackage ../packages/isla-system { };
  # The plugins' CLI, which the island runs to list them and their helpers.
  islaPlugin = islaPackages.isla-plugin;
  # Isla's C++ QML modules outside Quickshell (Isla.Graph, the System
  # glance's graphs), on the shell's QML import path (packages/isla-native
  # says why they are not built into Quickshell).
  islaNative = islaPackages.isla-native;
  # The video wallpapers' decoder (packages/isla-wallpaper-player): Isla
  # runs it in bubblewrap with no home, network, Wayland or D-Bus and
  # hands it the file as an fd (docs/wallpaper/README.md, "Videos").
  islaWallpaperPlayer = islaPackages.isla-wallpaper-player;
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
  # islaPaletteReapply activation step). A no-op when the island is not
  # running; `timeout` keeps a hung island from stalling a switch.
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
    ./drive.nix
    (lib.modules.importApply ./lock { inherit self shell; })
  ];

  options.modules.isla = {
    enable = lib.mkEnableOption "Isla, the island shell for Hyprland";
    plugins = lib.mkOption {
      type = lib.types.attrsOf lib.types.path;
      default = { };
      example = lib.literalExpression "{ hello = ./plugins/hello; }";
      description = ''
        Plugins to install, each folder under its id (docs/plugins). They
        are listed like any other and run only once enabled.
      '';
    };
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
    palette.enable =
      lib.mkEnableOption ''
        Isla's palette writer: Isla owns light and dark (Super+Shift+T) and the
        palette, and writes colors.json, ~/.config/hypr/isla-colors.lua, GTK's
        dconf keys and the app templates. The host's hyprland.lua must load
        `~/.config/hypr/isla-colors.lua` with `dofile`, so the borders survive a
        Hyprland restart. Off, nothing writes them: the island keeps its brand
        colors and the Appearance rows only show colors.json''
      // {
        default = true;
      };
    wallpaper.enable =
      lib.mkEnableOption ''
        Isla's wallpaper: a background layer per output, the Wallpaper page
        (Super+Shift+W) and, with the palette writer on its Wallpaper source,
        the palette following it. Off, the host draws its own''
      // {
        default = true;
      };
    bluetooth.defaultAgent =
      lib.mkEnableOption ''
        Isla's pairing agent as BlueZ's default (ISLA_BT_DEFAULT_AGENT=1):
        incoming pairings and service authorizations ask the island. Off,
        it stays a plain agent, for the pairings it starts itself, and
        another default agent may take them''
      // {
        default = true;
      };
    polkit.enable =
      lib.mkEnableOption ''
        Isla's polkit authentication agent: isla-system registers it for the
        display session and the island asks for the password in a dialog
        centred over the dimmed desktop. Off, the host runs its own agent:
        polkit takes one per session''
      // {
        default = true;
      };
    browser = {
      command = lib.mkOption {
        type = lib.types.str;
        default = "google-chrome-stable";
        example = "firefox";
        description = ''
          The web browser isla-open runs for links no Isla app takes and for
          files the viewer cannot open. It must be on PATH.
        '';
      };
      name = lib.mkOption {
        type = lib.types.str;
        default = "Chrome";
        description = "The browser's name in the default browser's desktop entry.";
      };
      icon = lib.mkOption {
        type = lib.types.str;
        default = "google-chrome";
        description = "The icon of the default browser's desktop entry.";
      };
    };
    nixos.switchCommand = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      example = "update-sys";
      description = ''
        The command the NixOS card's Switch runs, as the transient user unit
        isla-switch with ISLA_SWITCH=1 (shell/services/nixos/switch.sh): it
        must read no stdin, ask for elevation through polkit (pkexec) and
        print plain progress, which the card shows as its log. Null, the
        card has no Switch and the glance shows only switches run elsewhere.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    home.activation = {
      # A switch resets gtk-theme (the host's GTK module, in dconfSettings):
      # re-apply Isla's palette after it, a no-op when the island is not
      # running.
      islaPaletteReapply = lib.mkIf cfg.palette.enable (
        lib.hm.dag.entryAfter [ "dconfSettings" ] ''
          run ${paletteReapply}
        ''
      );
      # A switch may change a plugin's store path with plugins.json
      # untouched: rewrite it so a running island lists them again.
      islaPluginRescan = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
        run env XDG_STATE_HOME=${lib.escapeShellArg config.xdg.stateHome} ${lib.getExe islaPlugin} rescan || true
      '';
    };

    home.packages = [
      islaSandbox
      islaOpen
      islaDemo
      islaRestart
      islaPlugin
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
      # The island's Spotify, Slack, WhatsApp, Discord, Telegram and YouTube Music for the
      # rest of the desktop: other launchers list them, and their links open in the
      # island (isla-open). The island's own launcher skips isla-* entries,
      # it lists these apps already. isla-viewer (hidden) opens pictures and
      # videos in Isla Viewer, from Isla Files and any app's xdg-open.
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
        isla-ytmusic = {
          name = "YouTube Music";
          genericName = "Music Player";
          exec = "${lib.getExe islaOpen} ytmusic %u";
          icon = "youtube-music";
          categories = [
            "Audio"
            "Music"
            "Player"
            "AudioVideo"
          ];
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
        # The default web browser (modules.isla.browser), but for the links above.
        isla-browser = {
          name = "${cfg.browser.name} (Isla links)";
          exec = "${lib.getExe islaOpen} browser %U";
          icon = cfg.browser.icon;
          noDisplay = true;
          mimeType = [
            "x-scheme-handler/http"
            "x-scheme-handler/https"
          ];
        };
        isla-viewer = {
          name = "Isla Viewer";
          exec = "${lib.getExe islaOpen} viewer %f";
          icon = "image-x-generic";
          noDisplay = true;
          mimeType = viewerTypes;
        };
      };

      # Ahead of the apps the island replaces, and of Chrome for web links,
      # which isla-browser falls back to. Folders (xdg-open, Chrome's
      # Downloads) open in Isla Files, whose entry comes with its package
      # (xdg.portal below). Pictures and videos open in Isla Viewer, before
      # a host's own default for the same type (mkBefore and lists, as for
      # http, so the two merge instead of clashing).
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
      }
      // lib.genAttrs viewerTypes (_: lib.mkBefore [ "isla-viewer.desktop" ]);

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
    systemd.user.services.quickshell = {
      Unit = {
        PartOf = [ config.wayland.systemd.target ];
        # Restart on switch when the QML changes.
        X-Restart-Triggers = [ "${shell}" ];
      };
      # Print and the other screenshot keys are Hyprland events only the
      # island hears: while it is down they take the shot through
      # grimblast instead (isla-shot-fallback), and the island takes them
      # back once its QML is up (Capture.start, ISLA_SHOT_FALLBACK below),
      # not when the process forks. `-`: a session ending under it is no
      # failure. A list, so it merges with the lock's own stop hook.
      Service.ExecStopPost = [ "-${lib.getExe shotFallback} arm" ];
    };
    # The Spotify view runs shell/apps/spotify/setup/spotify_auth.py (OAuth
    # PKCE); the WhatsApp view hands page notifications to notify-send; Isla
    # Files starts isla-files, the calendar isla-calendar and Mail
    # isla-mail (both open the Online Accounts panel from the user's
    # profile, on PATH below); the Bluetooth page pairs through
    # isla-system; the Sound page moves
    # an app to another output with pw-metadata; night light runs
    # hyprsunset while the screen is warm, under util-linux's setpriv so it
    # dies with the island, and brightness runs ddcutil (the system side's
    # `modules.isla.ddc` gives it i2c); the System glance draws its graphs
    # with Isla.Graph, from QML_IMPORT_PATH. The launcher's modes read and
    # copy the clipboard (cliphist, wl-copy), calculate with qalc inside
    # bubblewrap (calc.js) and read the emoji names from ISLA_EMOJI_TEST; the palette
    # writer (palette.enable) runs matugen and dconf.
    # The screen tools (services/tools) pick a color with hyprpicker and
    # read a region's text with grimblast (Super+Shift+X's own selection)
    # and tesseract, its English and Portuguese data only. Capture
    # (services/capture) takes its shots itself and opens them, and their
    # folder, with xdg-open. The Wallhaven
    # page's searches and downloads run curl from isla-system, and its API
    # key goes to the keyring through libsecret's secret-tool.
    # The screen recorder (services/recorder/record.sh) runs
    # gpu-screen-recorder in a unit of its own (systemd-run, from the system
    # profile), picks a region with slurp and keeps its state with jq and
    # util-linux's flock; the system side's `modules.isla.recorder` lets it
    # capture without a prompt. The NixOS card's Switch
    # (services/nixos/switch.sh) runs nixos.switchCommand the same way, in
    # the unit isla-switch, with util-linux's flock and jq. The VPN reads
    # NordVPN's status when its tunnel link or route changes, which
    # iproute2's `ip monitor` reports (services/vpn/VpnLinks.qml).
    # ISLA_CHROME_MAJOR is the installed Chrome's major version, which the
    # Slack view reports: Slack warns that QtWebEngine's older Chromium will
    # stop being supported. The web views spell check with the dictionaries
    # under QTWEBENGINE_DICTIONARIES_PATH. The apps the launcher starts
    # inherit this PATH, so it ends as a login's does: the setuid wrappers
    # (sudo, pkexec) before the system profile's plain copies, and the
    # user's own bin folders.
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
            islaMail
            islaSystem
            islaPlugin
            islaPackages.isla-launch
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
            pkgs.iproute2
            pkgs.xdg-utils
            # Terminal apps from the launcher (isla-launch).
            pkgs.xdg-terminal-exec
          ]
          ++ lib.optionals cfg.palette.enable [
            pkgs.matugen
            pkgs.dconf
          ]
        )
      }:/run/wrappers/bin:${config.home.homeDirectory}/.local/bin:${config.home.homeDirectory}/.nix-profile/bin:/etc/profiles/per-user/${config.home.username}/bin:/run/current-system/sw/bin"
      "ISLA_CHROME_MAJOR=${lib.versions.major pkgs.google-chrome.version}"
      # The screenshot keys' fallback, which Capture.start disarms.
      "ISLA_SHOT_FALLBACK=${lib.getExe shotFallback}"
      "QTWEBENGINE_DICTIONARIES_PATH=${webDictionaries}/share/qtwebengine_dictionaries"
      "QML_IMPORT_PATH=${islaNative}/${pkgs.qt6.qtbase.qtQmlPrefix}"
      "QT_PLUGIN_PATH=${islaImageFormats}/${pkgs.qt6.qtbase.qtPluginPrefix}"
      # The file isla-native's emoji check tests (passthru.emojiTest).
      "ISLA_EMOJI_TEST=${islaNative.emojiTest}"
      # The Settings app's Keyboard: the layouts' names.
      "ISLA_XKB_RULES=${pkgs.xkeyboard_config}/share/X11/xkb/rules/evdev.lst"
      # The JavaScript engine's garbage collector runs in steps of at most
      # this many ms. Qt's default, 5, is a third of a 60 Hz frame and
      # stalled a 240 Hz island (4.2 ms frames) while Files read a
      # 10,000-entry folder; 2 keeps a step inside one.
      "QV4_GC_TIMELIMIT=2"
      # The sandboxed player and the bubblewrap it runs in: Isla Viewer
      # needs them on every install, video wallpapers too when Isla draws
      # the wallpaper. Neither turns wallpaper behaviour on by itself:
      # that waits for ISLA_WALLPAPER=1 below.
      "ISLA_WALLPAPER_PLAYER=${lib.getExe islaWallpaperPlayer}"
      "ISLA_BWRAP=${lib.getExe pkgs.bubblewrap}"
    ]
    ++ lib.optional cfg.palette.enable "ISLA_PALETTE_WRITER=1"
    ++ lib.optional cfg.wallpaper.enable "ISLA_WALLPAPER=1"
    ++ lib.optional cfg.bluetooth.defaultAgent "ISLA_BT_DEFAULT_AGENT=1"
    # Clipboard and privacy shows whether the Nix option keeps copies.
    ++ lib.optional cfg.clipboardPersist "ISLA_CLIP_PERSIST=1"
    ++ lib.optional cfg.polkit.enable "ISLA_POLKIT=1"
    # Isla Files' Packed backups and their browsing (modules/drive.nix).
    ++ lib.optional (
      cfg.drive.resticPasswordFile != null
    ) "ISLA_RESTIC_PASSWORD_FILE=${cfg.drive.resticPasswordFile}"
    # The NixOS card's Switch (nixos.switchCommand), quoted for systemd so
    # a command with arguments stays one variable; % is a specifier there.
    ++
      lib.optional (cfg.nixos.switchCommand != null)
        ''"ISLA_SWITCH_COMMAND=${
          lib.replaceStrings [ "\\" "\"" "%" ] [ "\\\\" "\\\"" "%%" ] cfg.nixos.switchCommand
        }"''
    # The island and its web views render on the NVIDIA card only, never on
    # the iGPU or a software driver. Qt Quick draws with EGL (glvnd would
    # fall back to Mesa); Chromium, on that driver, renders with Vulkan and
    # takes the first device the loader lists, which can be the iGPU. Only
    # NVIDIA's EGL vendor and Vulkan ICD are visible, so a broken NVIDIA
    # stack shows as an island that fails to draw instead of a silent
    # fallback. isla-sandbox drops both: it renders on the iGPU. They are
    # the island's alone: what it opens for the user (apps, links, folders,
    # panels) starts without them (shell/services/core/AppLaunch.qml).
    ++ lib.optionals nvidia [
      "__EGL_VENDOR_LIBRARY_FILENAMES=/run/opengl-driver/share/glvnd/egl_vendor.d/10_nvidia.json"
      "VK_DRIVER_FILES=/run/opengl-driver/share/vulkan/icd.d/nvidia_icd.json"
    ];

    # Isla's revision for the Settings app's About (facts.sh reads it): a
    # file, not the service's environment, so a commit that leaves the
    # QML alone never restarts the island.
    xdg.dataFile."isla/rev".text = "${self.shortRev or self.dirtyShortRev or "unknown"}\n";

    # Declared plugins, read only; the user's folder wins on the same id.
    xdg.dataFile."isla/plugins" = lib.mkIf (cfg.plugins != { }) {
      source = pkgs.linkFarm "isla-plugins" cfg.plugins;
    };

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
    # inherits) for the rest. Quickshell, the island included, reads the
    # GTK theme name; shell/shell.qml also names it, so the island does not
    # depend on the platform theme.
    gtk.iconTheme = lib.mkForce {
      name = "Isla";
      package = islaIcons;
    };

    # The island's binds and window rules, after the host's own config so
    # its unbinds override host binds in the default submap.
    # With the palette writer, Super+Shift+T is Isla's light and dark toggle;
    # with the wallpaper, Super+Shift+W its page.
    wayland.windowManager.hyprland.extraConfig = lib.mkAfter (
      builtins.readFile ./hyprland.lua
      + lib.optionalString cfg.palette.enable ''
        do
          local mainMod = "SUPER"
          -- Light and dark through Isla's palette writer (isla-theme IPC).
          hl.unbind(mainMod .. " + SHIFT + T")
          hl.bind(mainMod .. " + SHIFT + T", hl.dsp.exec_cmd("qs -c isla ipc call isla-theme toggle"))
        end
      ''
      + lib.optionalString cfg.wallpaper.enable ''
        do
          local mainMod = "SUPER"
          -- The Wallpaper page.
          hl.unbind(mainMod .. " + SHIFT + W")
          hl.bind(mainMod .. " + SHIFT + W", hl.dsp.exec_cmd("qs -c isla ipc call isla-wallpaper open"))
        end
      ''
    );
  };
}
