# Isla's system half: the Chrome policy behind the island's app links.
{
  config,
  lib,
  ...
}:
{
  options.modules.isla.enable = lib.mkEnableOption "the system side of Isla (Chrome link policy)";

  # The island replaces the Spotify, Slack, WhatsApp, Discord and Telegram
  # apps, and their sites hand links to an app through its scheme (slack://,
  # spotify:, whatsapp://, discord://, tg://), which isla-open answers (modules/home.nix). Chrome
  # launches those from the apps' own sites without asking first.
  # "https://slack.com" also matches every workspace's subdomain. Chrome
  # also stops asking to be the default browser: isla-browser is, and
  # hands it every link the island does not take.
  config = lib.mkIf config.modules.isla.enable {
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
  };
}
