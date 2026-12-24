# Isla's login screen: greetd's default_session runs isla-greeter-session, a minimal Hyprland whose only client is shell/greeter.qml (Isla's Quickshell). The live ISO and the VM keep their autologin (`islaos.greeter.enable = false`); the installed system asks for the password.
#
# Imported by ../islaos/system.nix with `self`. The greeter talks to greetd
# over $GREETD_SOCK (Quickshell.Services.Greetd) and starts the user's
# session itself (start-hyprland, as the autologin did); it lists the
# accounts from /etc/passwd and remembers the last one in
# /var/cache/isla-greeter. Restart and Shut down go to logind, which lets
# the greeter's own active session ask.
{ self }:
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.islaos.greeter;
  islaPackages = self.packages.${pkgs.stdenv.hostPlatform.system};
  quickshell = islaPackages.quickshell-webengine;
  hyprland = config.programs.hyprland.package;
  # The same store path as the island's QML (modules/home.nix).
  shell = builtins.path {
    path = ../../shell;
    name = "isla";
  };
  cache = "/var/cache/isla-greeter";

  # Quickshell's login screen, then the end of the greeter's compositor.
  run = pkgs.writeShellApplication {
    name = "isla-greeter-run";
    runtimeInputs = [
      hyprland
      pkgs.systemd
      pkgs.coreutils
      pkgs.procps
    ];
    runtimeEnv = {
      ISLA_GREETER_BACKDROP = "${./backdrop.png}";
      ISLA_GREETER_QS = "${quickshell}/bin/qs";
      ISLA_GREETER_CONFIG = "${shell}/greeter.qml";
      ISLA_GREETER_CMD = "${hyprland}/bin/start-hyprland";
      ISLA_GREETER_CACHE = cache;
      ISLA_DEV = "0";
      # Isla's native modules (Isla.Fade, the theme's crossfade).
      QML_IMPORT_PATH = "${islaPackages.isla-native}/${pkgs.qt6.qtbase.qtQmlPrefix}";
    };
    text = builtins.readFile ./run.sh;
  };

  session = pkgs.writeShellApplication {
    name = "isla-greeter-session";
    runtimeInputs = [
      hyprland
      pkgs.coreutils
    ];
    runtimeEnv = {
      ISLA_GREETER_HYPR_CONFIG = "${./hyprland.lua}";
      ISLA_GREETER_RUN = lib.getExe run;
      ISLA_GREETER_KB = config.services.xserver.xkb.layout;
      ISLA_GREETER_KB_VARIANT = config.services.xserver.xkb.variant;
      ISLA_GREETER_CACHE = cache;
      # The plain arrow, not Hyprland's own cursor.
      XCURSOR_THEME = "Adwaita";
      XCURSOR_SIZE = "24";
      XCURSOR_PATH = "${pkgs.adwaita-icon-theme}/share/icons";
    };
    text = builtins.readFile ./session.sh;
  };
in
{
  options.islaos.greeter.enable =
    lib.mkEnableOption "Isla's login screen (greetd's greeter) in place of the autologin"
    // {
      default = true;
    };

  config = lib.mkIf cfg.enable {
    services.greetd = {
      enable = true;
      settings.default_session = {
        user = "greeter";
        command = lib.getExe session;
      };
    };
    # The greeter's own folder: the last user, Quickshell's caches, and the
    # Isla settings the screen reads (state.json): dark, as the mock draws
    # it, since the greeter user has no theme of its own.
    systemd.tmpfiles.rules = [
      "d ${cache} 0755 greeter greeter -"
      "d ${cache}/isla 0755 greeter greeter -"
      ''f+ ${cache}/isla/state.json 0644 greeter greeter - {"appearance":"dark"}''
    ];
  };
}
