# What modules.isla.apps, keybinds and settings resolve to: which apps are on, the Lua prelude of ../hyprland.lua, the file the shell reads and the screenshot fallback's keys.
{
  cfg,
  lib,
  pkgs,
}:
let
  binds = import ./binds.nix { inherit lib; };
  known = binds.actions ../hyprland.lua;
  configured = binds.check "modules.isla.keybinds" known cfg.keybinds;

  appOn = name: cfg.apps.${name}.enable;
  appsOff = builtins.filter (n: !appOn n) (builtins.attrNames cfg.apps);
  # Only the web apps have `restyle`.
  appsOriginal = builtins.filter (n: !(cfg.apps.${n}.restyle or true)) (builtins.attrNames cfg.apps);
  # An app that is off has no key; neither has joining a meeting without
  # the calendar.
  offActions = appsOff ++ lib.optional (!appOn "calendar") "joinMeeting";
  overrides = configured // lib.genAttrs offActions (_: [ ]);

  # The window switcher commits when its modifier is released.
  switcherKeys = lib.concatMap (n: overrides.${n} or [ ]) [
    "switcherNext"
    "switcherPrev"
  ];
  oneModifier =
    key:
    lib.count (
      m:
      builtins.elem m [
        "ALT"
        "SUPER"
        "CTRL"
      ]
    ) (lib.init (lib.splitString " + " key)) == 1;

  # Features' keys to replace: each default key of a changed action, to the
  # action's new keys (all on the first, none on the rest).
  featureKeys = lib.listToAttrs (
    lib.concatLists (
      lib.mapAttrsToList (
        name: keys:
        lib.imap0 (
          i: default: lib.nameValuePair (binds.combo default) (if i == 0 then map binds.combo keys else [ ])
        ) known.${name}
      ) overrides
    )
  );

  settings = import ./settings.nix { inherit lib; } cfg.settings;

  data =
    lib.optionalAttrs (appsOff != [ ]) { inherit appsOff; }
    // lib.optionalAttrs (appsOriginal != [ ]) { inherit appsOriginal; }
    // lib.optionalAttrs (featureKeys != { }) { keys = featureKeys; }
    // lib.optionalAttrs (settings != { }) { inherit settings; };

  # The screenshot keys ../shot-fallback.sh takes over, when not the defaults.
  shotEnv =
    lib.mapAttrs'
      (name: variable: lib.nameValuePair variable (lib.concatStringsSep ";" overrides.${name}))
      (
        lib.filterAttrs (name: _: overrides ? ${name}) {
          capture = "ISLA_SHOT_AREA";
          screenshotMonitor = "ISLA_SHOT_OUTPUT";
          screenshotWindow = "ISLA_SHOT_ACTIVE";
        }
      );
in
{
  inherit appOn settings shotEnv;

  # The shell's side of the choices, null with nothing to tell it.
  file = if data == { } then null else pkgs.writeText "isla-nix.json" (builtins.toJSON data);

  prelude =
    assert lib.assertMsg (builtins.all oneModifier switcherKeys)
      "modules.isla.keybinds: switcherNext and switcherPrev commit when their modifier is released, so each key needs exactly one of ALT, SUPER or CTRL (plus SHIFT).";
    ''
      isla_binds = {
        keys = ${binds.luaKeys overrides},
        palette = ${lib.boolToString cfg.palette.enable},
        wallpaper = ${lib.boolToString cfg.wallpaper.enable},
        lock = ${if cfg.lock.command == null then "false" else binds.luaString cfg.lock.command},
      }
    '';
}
