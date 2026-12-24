# The systemd user units of the lock and the idle: isla-lock, isla-idle, its settings path unit and
# quickshell's environment. Called by ./default.nix.
{
  lib,
  pkgs,
  target,
  islaLock,
  islaLockBake,
  islaLockSession,
  islaIdle,
  idleSettingsChanged,
  # modules.isla's choices as the shell reads them, or null.
  nixFile,
}:
{
  services = {
    # The lock, in a unit of its own: whatever asks for it (isla-idle,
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
        Environment = lib.optional (nixFile != null) "ISLA_NIX_CONFIG=${nixFile}";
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
        Description = "Isla idle: lock and monitors off";
        PartOf = [ target ];
        After = [ target ];
        StartLimitIntervalSec = 0;
      };
      Service = {
        ExecStart = lib.getExe islaIdle;
        Environment = [ "ISLA_LOCKER=${lib.getExe islaLock}" ];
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

  # isla-idle reads idle.json once: a change to idle.json (the Settings
  # app) restarts it with the new values; a lock running then stays.
  paths.isla-idle-settings = {
    Unit.Description = "Isla idle settings (idle.json)";
    Path.PathChanged = "%S/isla/idle.json";
    Install.WantedBy = [ target ];
  };
}
