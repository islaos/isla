# Isla's lock screen and idle behind `modules.isla.lock.enable` (on by
# default): isla-lock.service (../../shell/lock.qml in a Quickshell process
# of its own, under ./isla-lock-session.sh, which starts it again if it
# dies while locked), `isla-lock` (./isla-lock.sh) that starts it, the idle
# daemon isla-idle (packages/isla-idle: lock on logind's Lock and before
# sleep, Lock after and Turn off monitors after from Isla's idle.json), the
# lock's backdrops baked ahead (./lock-bake.sh), Super+L, the island's
# Lock and Suspend going through isla-lock (ISLA_LOCKER), and Hyprland's
# misc:allow_session_lock_restore.
#
# The PAM service is the system's half: the NixOS module's
# `modules.isla.lock.enable` adds security.pam.services.isla-lock, without
# which nothing could unlock (PAM falls back to `other`, which denies).
#
# ../home.nix applies `self` and `shell` (lib.modules.importApply): the lock
# runs on Isla's own Quickshell, the same QML store path as the island.
{ self, shell }:
{
  config,
  lib,
  pkgs,
  osConfig ? null,
  ...
}:
let
  cfg = config.modules.isla;
  inherit
    (import ./packages.nix {
      inherit
        self
        shell
        config
        lib
        pkgs
        ;
    })
    islaLockBake
    islaLockSession
    islaLock
    islaIdle
    idleSettingsChanged
    ;

  target = config.wayland.systemd.target;
  hasPam = osConfig != null && (osConfig.security.pam.services ? isla-lock);
in
{
  options.modules.isla.lock.command = lib.mkOption {
    type = lib.types.nullOr lib.types.str;
    default = null;
    internal = true;
    description = "isla-lock, for the lock key of ../hyprland.lua; null without Isla's lock.";
  };

  options.modules.isla.lock.enable =
    lib.mkEnableOption ''
      Isla's lock screen (isla-lock) and idle (isla-idle): Super+L, lock on
      sleep and after idle, Turn off monitors after idle. Needs the NixOS
      module's modules.isla.lock.enable (on by default too) for its PAM
      service. Off, the host brings its own locker
    ''
    // {
      default = true;
    };

  config = lib.mkIf (cfg.enable && cfg.lock.enable) {
    assertions = [
      {
        assertion = osConfig == null || hasPam;
        message = "modules.isla.lock.enable needs the NixOS side too (nixosModules.default, modules.isla.lock.enable): without the isla-lock PAM service nothing can unlock.";
      }
    ];
    warnings =
      lib.optional (osConfig == null)
        "modules.isla.lock.enable: make sure /etc/pam.d/isla-lock exists (the NixOS module's modules.isla.lock.enable adds it); without it nothing can unlock.";

    home.packages = [ islaLock ];
    modules.isla.lock.command = lib.getExe islaLock;

    systemd.user = import ./units.nix {
      inherit
        lib
        pkgs
        target
        islaLock
        islaLockBake
        islaLockSession
        islaIdle
        idleSettingsChanged
        ;
      nixFile = (import ../options/resolve.nix { inherit cfg lib pkgs; }).file;
    };

    wayland.windowManager.hyprland.extraConfig = lib.mkAfter ''
      do
        -- A lock screen that dies leaves the session locked (ext-session-lock);
        -- a new one may then take the lock over, as isla-lock's supervisor
        -- does when it starts the lock screen again. The trade-off: any process
        -- of the user's can kill the lock screen and take the lock over to
        -- unlock it. Someone at the locked machine cannot run one, and malware
        -- already running as the user is outside what a screen lock guards;
        -- without it, a crashed lock screen leaves Hyprland's red screen until
        -- a console fixes it. Only with Isla's lock on.
        hl.config({ misc = { allow_session_lock_restore = true } })
      end
    '';
  };
}
