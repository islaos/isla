# islaOS's base Hyprland config (../islaos/hyprland.lua) for the islaOS user, with the installer's keyboard layout and the keys of islaos.keybinds.
{ config, lib, ... }:
let
  binds = import ./binds.nix { inherit lib; };
  keys = binds.check "islaos.keybinds" (binds.actions ../islaos/hyprland.lua) config.islaos.keybinds;
  inherit (config.islaos) user;
  inherit (config.home-manager.users.${user}.modules.isla) browser;
  inherit (config.services.xserver) xkb;
  # The keyboard layout and variant the installer picked, for Hyprland as well as the
  # console (services.xserver.xkb is only the setting, no X server runs).
  hyprlandConfig =
    builtins.replaceStrings
      [ ''kb_layout = "us", kb_variant = ""'' ]
      [ ''kb_layout = "${xkb.layout}", kb_variant = "${xkb.variant}"'' ]
      (builtins.readFile ../islaos/hyprland.lua);
in
{
  options.islaos.keybinds = lib.mkOption {
    inherit (binds) type;
    default = { };
    example = {
      terminal = "SUPER + SHIFT + Return";
      browser = null;
    };
    description = ''
      Keys of islaOS's base binds by action name, as
      modules.isla.keybinds: terminal, browser, close, fullscreen, float,
      focusLeft (Right, Up, Down), workspace1 to workspace9,
      moveToWorkspace1 to moveToWorkspace9, windowDrag, windowResize.
    '';
  };

  # mkBefore: a user's own extraConfig (local.nix) comes after the base,
  # so it can override it.
  config.home-manager.users.${user}.wayland.windowManager.hyprland.extraConfig = lib.mkBefore (
    ''
      islaos_binds = {
        keys = ${binds.luaKeys keys},
        browser = ${binds.luaString browser.command},
      }
    ''
    + hyprlandConfig
  );
}
