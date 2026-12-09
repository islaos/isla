# Focus's system half: focus-apply as root (a timer each minute and a path unit on the user's files) keeps /etc/hosts' block and status.json, and the `focus` command.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.modules.isla.focus;
  dir = "/var/lib/focus";
  group = config.users.users.${cfg.user}.group;

  apply = pkgs.writeShellApplication {
    name = "focus-apply";
    runtimeInputs = with pkgs; [
      coreutils
      gawk
      gnused
      jq
      glibc.bin
      iproute2
    ];
    text = ''
      export ISLA_FOCUS_JQ=${./focus-state.jq}
    ''
    + builtins.readFile ./focus-apply.sh;
  };

  cli = pkgs.writeShellApplication {
    name = "focus";
    runtimeInputs = with pkgs; [
      coreutils
      jq
    ];
    text = builtins.readFile ./focus-cli.sh;
  };
in
{
  options.modules.isla.focus = {
    enable = lib.mkEnableOption "Focus: distracting sites blocked in /etc/hosts on a schedule, edited from the island";
    user = lib.mkOption {
      type = lib.types.str;
      example = "alice";
      description = "The user whose island edits Focus: owns config.json and pause-until in ${dir}.";
    };
  };

  config = lib.mkIf cfg.enable {
    # A copy instead of a store symlink, so focus-apply can rewrite it. Each
    # switch restores the plain file; the next run puts the block back.
    environment = {
      etc.hosts.mode = "0644";
      systemPackages = [ cli ];
    };

    systemd = {
      # Sticky and group writable: the island replaces its own files there
      # (atomic writes), and no one but root removes root's status.json and
      # locked.json.
      tmpfiles.rules = [
        "d ${dir} 1775 root ${group} -"
        "f ${dir}/pause-until 0644 ${cfg.user} ${group} -"
      ];

      services.focus-apply = {
        description = "Apply Isla's Focus block to /etc/hosts";
        environment.ISLA_FOCUS_USER = cfg.user;
        serviceConfig = {
          Type = "oneshot";
          ExecStart = lib.getExe apply;
          NoNewPrivileges = true;
          PrivateTmp = true;
        };
      };

      timers.focus-apply = {
        wantedBy = [ "timers.target" ];
        timerConfig = {
          OnBootSec = "10s";
          OnCalendar = "*:*:00";
          AccuracySec = "1s";
        };
      };

      paths.focus-apply = {
        wantedBy = [ "paths.target" ];
        pathConfig.PathChanged = [
          "${dir}/pause-until"
          "${dir}/config.json"
        ];
      };
    };
  };
}
