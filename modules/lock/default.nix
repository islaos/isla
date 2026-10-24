# Isla's lock screen and idle behind `modules.isla.lock.enable` (off by
# default): isla-lock.service (../../shell/lock.qml in a Quickshell process
# of its own, under ./isla-lock-session.sh, which starts it again if it
# dies while locked), `isla-lock` (./isla-lock.sh) that starts it, hypridle
# as isla-idle (./isla-idle.sh: lock on logind's Lock and before sleep,
# Lock after and Turn off monitors after from Isla's idle.json), the
# lock's backdrops baked ahead (./lock-bake.sh), Super+L, the island's
# Lock and Suspend going through isla-lock (ISLA_LOCKER), and Hyprland's
# misc:allow_session_lock_restore.
#
# Noctalia locks today, so this waits for the Noctalia removal to be on;
# while it is on, Noctalia's lock screen is turned off (its logind
# integration would answer the same Lock signal, and it locks before
# sleep). The PAM service is the system's half: the NixOS module's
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

  target = config.wayland.systemd.target;
  hasPam = osConfig != null && (osConfig.security.pam.services ? isla-lock);
in
{
  options.modules.isla.lock.enable = lib.mkEnableOption ''
    Isla's lock screen (isla-lock) and idle (hypridle): Super+L, lock on
    sleep and after idle, Turn off monitors after idle. Turns Noctalia's
    lock screen off. Needs the NixOS module's modules.isla.lock.enable for
    its PAM service
  '';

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

    systemd.user = {
      services = {
        # The lock, in a unit of its own: whatever asks for it (hypridle,
        # the island, Super+L) only starts this unit, so stopping,
        # restarting or switching them never takes a lock down with their
        # cgroup. Static: started on demand, never at login. A switch
        # keeps a running lock as it is (keep-old: a new lock.qml applies
        # to the next lock). Not PartOf the graphical session, which would
        # only add a way to stop a lock: when Hyprland exits, the lock
        # screen loses its connection and the supervisor, seeing the
        # compositor gone, ends.
        isla-lock = {
          Unit = {
            Description = "Isla lock screen";
            After = [ target ];
            X-SwitchMethod = "keep-old";
          };
          Service = {
            ExecStart = lib.getExe islaLockSession;
            Restart = "no";
          };
        };

        # The island's Lock and Suspend run isla-lock and wait for its
        # lock (shell/services/power/Session.qml), and it bakes the lock's
        # backdrops. The facts it leaves for the lock go with it, a crash
        # included, so the lock never shows an old count.
        quickshell.Service = {
          Environment = [
            "ISLA_LOCKER=${lib.getExe islaLock}"
            "ISLA_LOCK_BAKE=${lib.getExe islaLockBake}"
          ];
          ExecStopPost = [ "${pkgs.coreutils}/bin/rm -f %t/isla-lock.json" ];
        };

        # No start limit: a few quick idle.json changes (a restart each)
        # must never leave it failed, with no idle lock and no lock before
        # sleep.
        isla-idle = {
          Unit = {
            Description = "Isla idle: lock and monitors off (hypridle)";
            PartOf = [ target ];
            After = [ target ];
            StartLimitIntervalSec = 0;
          };
          Service = {
            ExecStart = lib.getExe islaIdle;
            Restart = "always";
            RestartSec = 1;
          };
          Install.WantedBy = [ target ];
        };

        # Started by the path unit below, as often as the file changes.
        isla-idle-settings = {
          Unit = {
            Description = "Restart Isla idle for new settings";
            StartLimitIntervalSec = 0;
          };
          Service = {
            Type = "oneshot";
            ExecStart = "${idleSettingsChanged}";
          };
        };
      };

      # hypridle reads its config once: a change to idle.json (the Settings
      # app) restarts it with the new values; a lock running then stays.
      paths.isla-idle-settings = {
        Unit.Description = "Isla idle settings (idle.json)";
        Path.PathChanged = "%S/isla/idle.json";
        Install.WantedBy = [ target ];
      };
    };

    wayland.windowManager.hyprland.extraConfig = lib.mkAfter ''
      # Super+L locks with Isla's lock; replaces the host's Noctalia bind.
      unbind = $mainMod, L
      bind = $mainMod, L, exec, ${lib.getExe islaLock}

      # A lock screen that dies leaves the session locked (ext-session-lock);
      # a new one may then take the lock over, as isla-lock's supervisor
      # does when it starts the lock screen again. The trade-off: any process
      # of the user's can kill the lock screen and take the lock over to
      # unlock it. Someone at the locked machine cannot run one, and malware
      # already running as the user is outside what a screen lock guards;
      # without it, a crashed lock screen leaves Hyprland's red screen until
      # a console fixes it. Only with Isla's lock on.
      misc:allow_session_lock_restore = true
    '';

    # One locker: Noctalia's lock screen, its logind integration and its
    # lock before suspend go off.
    programs.noctalia.settings.lockscreen = {
      enabled = false;
      lock_before_suspend = false;
    };
  };
}
