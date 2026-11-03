# Isla Files' Google Drive backups (docs/drive/README.md): every 15 minutes
# `isla-files drive due` starts the backups whose daily time passed, whose
# upload limit wait ended or that wait for the internet, so nothing hangs on
# the island being up. Persistent: a tick missed while the machine slept
# runs when it wakes. Each run is its own unit (systemd-run, from the system
# profile on PATH) and rclone comes with isla-files. Idle IO and a low
# priority keep a night's upload out of the way of the desk.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.modules.isla;
  islaFiles = pkgs.callPackage ../packages/isla-files { };
in
{
  config = lib.mkIf cfg.enable {
    systemd.user = {
      services.isla-drive-backups = {
        Unit.Description = "Isla Files backups to Google Drive that are due";
        Service = {
          Type = "oneshot";
          ExecStart = "${islaFiles}/bin/isla-files drive due";
          Environment = [
            "PATH=/etc/profiles/per-user/${config.home.username}/bin:/run/current-system/sw/bin"
          ];
          Nice = 10;
          IOSchedulingClass = "idle";
        };
      };
      timers.isla-drive-backups = {
        Unit.Description = "Isla Files backups to Google Drive, every 15 minutes";
        Timer = {
          OnCalendar = "*:0/15";
          Persistent = true;
        };
        Install.WantedBy = [ "timers.target" ];
      };
    };
  };
}
