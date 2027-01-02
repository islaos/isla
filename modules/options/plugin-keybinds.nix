# modules.isla.pluginKeybinds: keys for the plugins' commands, as Hyprland binds after Isla's own.
{ config, lib, ... }:
let
  cfg = config.modules.isla;
  binds = import ./binds.nix { inherit lib; };
  name = "modules.isla.pluginKeybinds";
  # A name goes into a shell command.
  valid = command: builtins.match "[a-z0-9.-]+:[a-z0-9-]+" command != null;
  keys =
    assert lib.assertMsg (builtins.all valid (
      builtins.attrNames cfg.pluginKeybinds
    )) ''${name}: each name is "<plugin>:<command>", such as "hello:show".'';
    binds.check name cfg.pluginKeybinds cfg.pluginKeybinds;
  bind = command: key: ''
    hl.unbind(${binds.luaString key})
    hl.bind(${binds.luaString key}, hl.dsp.exec_cmd("qs -c isla ipc call isla-plugins run ${command} '''"))
  '';
in
{
  options.modules.isla.pluginKeybinds = lib.mkOption {
    inherit (binds) type;
    default = { };
    example = {
      "hello:show" = "SUPER + R";
    };
    description = ''
      Keys for the plugins' commands, by "<plugin>:<command>" (what
      `isla-plugins run` takes): one combination or a list of them. They
      replace a host bind on the same key.
    '';
  };

  config = lib.mkIf (cfg.enable && cfg.pluginKeybinds != { }) {
    wayland.windowManager.hyprland.extraConfig = lib.mkOrder 1600 (
      lib.concatStrings (lib.concatLists (lib.mapAttrsToList (c: map (bind c)) keys))
    );
  };
}
