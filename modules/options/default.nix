# The options choosing what Isla runs and how: modules.isla.apps, keybinds, settings and ocr.
{ lib, ... }:
let
  apps = {
    slack = "Slack";
    whatsapp = "WhatsApp";
    discord = "Discord";
    telegram = "Telegram";
    spotify = "Spotify";
    ytmusic = "YouTube Music";
    files = "Isla Files";
    calendar = "Calendar";
    mail = "Mail";
  };
  binds = import ./binds.nix { inherit lib; };
  # The apps that are their maker's site, restyled by Isla.
  sites = [
    "slack"
    "whatsapp"
    "discord"
    "telegram"
    "ytmusic"
  ];
in
{
  imports = [ ./plugin-keybinds.nix ];

  options.modules.isla = {
    apps = lib.mapAttrs (
      name: title:
      lib.optionalAttrs (builtins.elem name sites) {
        restyle = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = ''
            ${title} redesigned in Isla's look. Off, the site is drawn as its
            maker draws it, still in the island with its notifications and
            counts. The user can also turn it off in Settings, Apps.
          '';
        };
      }
      // {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = ''
            ${title} in the island. Off, it is gone: no launcher result, hub
            button, glance, notifications, background process, key, desktop
            entry or link handler. Its login data stays on disk.
          '';
        };
      }
    ) apps;

    keybinds = lib.mkOption {
      inherit (binds) type;
      default = { };
      example = {
        slack = "SUPER + SHIFT + A";
        ytmusic = null;
      };
      description = ''
        Keys by action name, in place of the defaults: one combination, a
        list of them, or null (or an empty list) for no key. The actions are
        the `bind` lines of modules/hyprland.lua (docs/configuration.md).
      '';
    };

    settings = lib.mkOption {
      type = lib.types.attrsOf lib.types.anything;
      default = { };
      example = {
        uiScale = 1.1;
        hover = "expand";
      };
      description = ''
        The shell's saved settings (the keys of state.json,
        shell/services/state/IslaSettings.qml). They win over what the user
        chose in the island, without overwriting it. Runtime state (the
        *Running keys, gameRestore, guideSeen, calendarSetUp), appsOff and
        appsOriginal (see apps) cannot be set.
      '';
    };

    ocr.languages = lib.mkOption {
      type = lib.types.nonEmptyListOf lib.types.str;
      default = [
        "por"
        "eng"
      ];
      example = [
        "eng"
        "deu"
      ];
      description = ''
        Tesseract's languages for "Text from a region", the first one
        preferred.
      '';
    };
  };
}
