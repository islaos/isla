# Isla's system half: the Chrome policy behind the island's app links, i2c access for monitor brightness over DDC/CI, the lock screen's PAM service, the screen recorder's capture, the binary cache, and Focus (modules/focus).
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.modules.isla;
in
{
  imports = [
    ./browser-tabs.nix
    ./focus/focus.nix
  ];

  options.modules.isla = {
    enable = lib.mkEnableOption "the system side of Isla (Chrome link policy)";
    # The patched Qt is a Chromium build, hours long: the cache has it built.
    cache.enable =
      lib.mkEnableOption "Isla's binary cache (cache.islaos.org), so Nix fetches the patched Qt instead of compiling it"
      // {
        default = true;
      };
    # The Display page's brightness sliders and the brightness keys run
    # ddcutil, which needs the i2c devices: the kernel module and the
    # group that may open them.
    ddc = {
      enable = lib.mkEnableOption "monitor brightness over DDC/CI (i2c access for ddcutil and isla-system)";
      users = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ ];
        example = [ "alice" ];
        description = "Users added to the i2c group, so their island can reach the monitors.";
      };
    };
    # The settings of Logitech mice and headsets, and the battery and
    # connection of Keychron keyboards (isla-system's
    # `peripherals`) need their hidraw nodes.
    peripherals.enable = lib.mkEnableOption "settings for Logitech mice and headsets and the state of Keychron keyboards (hidraw access for the seated user)";
    # isla-lock (the Home Manager module's modules.isla.lock.enable) checks
    # the password through its own PAM service: the host's default auth
    # (pam_unix), as for any screen locker.
    lock.enable = lib.mkEnableOption "the isla-lock PAM service, for Isla's lock screen" // {
      default = true;
    };
    # The screen recorder's gpu-screen-recorder captures a monitor through
    # gsr-kms-server, which needs CAP_SYS_ADMIN to read the display's
    # framebuffers: nixpkgs' module installs it with that capability
    # (/run/wrappers, which the recorder finds first). Without it the
    # recorder asks for the capability through pkexec every time.
    recorder.enable = lib.mkEnableOption "screen recording without a prompt (gsr-kms-server with CAP_SYS_ADMIN)";
  };

  config = lib.mkIf cfg.enable (
    lib.mkMerge [
      {
        # The island replaces the Spotify, Slack, WhatsApp, Discord and Telegram
        # apps, and their sites hand links to an app through its scheme (slack://,
        # spotify:, whatsapp://, discord://, tg://), which isla-open answers (modules/home.nix). Chrome
        # launches those from the apps' own sites without asking first.
        # "https://slack.com" also matches every workspace's subdomain. Chrome
        # also stops asking to be the default browser: isla-browser is, and
        # hands it every link the island does not take.
        environment.etc."opt/chrome/policies/managed/isla.json".text = builtins.toJSON {
          AutoLaunchProtocolsFromOrigins = [
            {
              protocol = "slack";
              allowed_origins = [ "https://slack.com" ];
            }
            {
              protocol = "spotify";
              allowed_origins = [ "https://open.spotify.com" ];
            }
            {
              protocol = "whatsapp";
              allowed_origins = [
                "https://whatsapp.com"
                "https://wa.me"
              ];
            }
            {
              protocol = "discord";
              allowed_origins = [ "https://discord.com" ];
            }
            {
              protocol = "tg";
              allowed_origins = [ "https://t.me" ];
            }
          ];
          DefaultBrowserSettingEnabled = false;
        };
      }
      (lib.mkIf cfg.cache.enable {
        nix.settings = {
          extra-substituters = [ "https://cache.islaos.org" ];
          extra-trusted-public-keys = [ "isla-cache-1:x8tKEMJ+tyYguvO1cp0aGk8xVKeakbuJvTBXegSnqz0=" ];
        };
      })
      (lib.mkIf cfg.ddc.enable {
        hardware.i2c.enable = true;
        users.users = lib.genAttrs cfg.ddc.users (_: {
          extraGroups = [ config.hardware.i2c.group ];
        });
      })
      (lib.mkIf cfg.peripherals.enable {
        # A file of its own: uaccess must be tagged before 73-seat-late.
        services.udev.packages = [
          (pkgs.writeTextDir "lib/udev/rules.d/70-isla-peripherals.rules" ''
            KERNEL=="hidraw*", SUBSYSTEM=="hidraw", KERNELS=="*:046D:*", TAG+="uaccess"
            KERNEL=="hidraw*", SUBSYSTEM=="hidraw", KERNELS=="0003:3434:*", TAG+="uaccess"
          '')
        ];
      })
      (lib.mkIf cfg.lock.enable {
        security.pam.services.isla-lock = { };
      })
      (lib.mkIf cfg.recorder.enable {
        programs.gpu-screen-recorder.enable = true;
      })
    ]
  );
}
