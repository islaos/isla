# The lock's and the idle's scripts as packages: isla-lock-bake, isla-lock-session, isla-lock and isla-idle.
# Called by ./default.nix with the module's arguments.
{
  self,
  shell,
  config,
  lib,
  pkgs,
}:
let
  cfg = config.modules.isla;
  quickshell = self.packages.${pkgs.stdenv.hostPlatform.system}.quickshell-webengine;
  hyprland = config.wayland.windowManager.hyprland;
  # hyprctl, for the lock's keyboard and hypridle's monitors off.
  hyprctl = lib.optional (hyprland.enable && hyprland.finalPackage != null) hyprland.finalPackage;

  # The lock's backdrop for one screen: its wallpaper blurred once.
  islaLockBake = pkgs.writeShellApplication {
    name = "isla-lock-bake";
    runtimeInputs = [
      pkgs.imagemagick
      pkgs.coreutils
      pkgs.findutils
    ];
    text = builtins.readFile ./lock-bake.sh;
  };

  # isla-lock.service's supervisor. The wrapper pins the lock's config,
  # Quickshell, PAM directory and baker, keeps the lock's test hooks off
  # and Quickshell's crash handler out, whatever the unit's environment
  # holds (runtimeEnv exports come first and win). The lock screen itself
  # runs busctl (the locked hint, power calls), gdbus (the resume) and
  # hyprctl (the keyboard) from this PATH.
  islaLockSession = pkgs.writeShellApplication {
    name = "isla-lock-session";
    runtimeInputs = [
      pkgs.util-linux
      pkgs.systemd
      pkgs.coreutils
      pkgs.gnused
      pkgs.glib.bin
    ]
    ++ hyprctl;
    runtimeEnv = {
      ISLA_LOCK_QS = "${quickshell}/bin/qs";
      ISLA_LOCK_CONFIG = "${shell}/lock.qml";
      ISLA_LOCK_PAM_DIR = "/etc/pam.d";
      ISLA_LOCK_BAKE = lib.getExe islaLockBake;
      ISLA_DEV = "0";
      QS_DISABLE_CRASH_HANDLER = "1";
      # Isla's native modules (Isla.Fade, the theme's crossfade), as the
      # island has them.
      QML_IMPORT_PATH = "${
        self.packages.${pkgs.stdenv.hostPlatform.system}.isla-native
      }/${pkgs.qt6.qtbase.qtQmlPrefix}";
    }
    # The backdrop follows Isla's wallpaper when Isla draws it.
    // lib.optionalAttrs cfg.wallpaper.enable { ISLA_WALLPAPER = "1"; };
    text = builtins.readFile ./isla-lock-session.sh;
  };

  islaLock = pkgs.writeShellApplication {
    name = "isla-lock";
    runtimeInputs = [
      pkgs.util-linux
      pkgs.systemd
    ];
    text = builtins.readFile ./isla-lock.sh;
  };

  islaIdle = pkgs.writeShellApplication {
    name = "isla-idle";
    runtimeInputs = [
      pkgs.hypridle
      pkgs.jq
      pkgs.systemd
    ]
    ++ hyprctl;
    runtimeEnv.ISLA_LOCKER = lib.getExe islaLock;
    text = builtins.readFile ./isla-idle.sh;
  };

  # The path unit's job when idle.json changes: a running isla-idle
  # restarts with the new settings; a failed one (for any reason) is reset
  # and started again, which try-restart alone never does (it only restarts
  # an active unit). One stopped by hand stays stopped.
  idleSettingsChanged = pkgs.writeShellScript "isla-idle-settings" ''
    systemctl=${pkgs.systemd}/bin/systemctl
    if $systemctl --user is-failed --quiet isla-idle.service; then
      $systemctl --user reset-failed isla-idle.service
      exec $systemctl --user start isla-idle.service
    fi
    exec $systemctl --user try-restart isla-idle.service
  '';
in
{
  inherit
    islaLockBake
    islaLockSession
    islaLock
    islaIdle
    idleSettingsChanged
    ;
}
