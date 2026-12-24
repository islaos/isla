# The desktop entry of each of Isla's apps that has one, by app id: its names, categories and the link scheme it takes (../desktop.nix).
{
  spotify = {
    name = "Spotify";
    genericName = "Music Player";
    scheme = "spotify";
    categories = [
      "Audio"
      "Music"
      "Player"
      "AudioVideo"
    ];
  };
  ytmusic = {
    name = "YouTube Music";
    genericName = "Music Player";
    icon = "youtube-music";
    categories = [
      "Audio"
      "Music"
      "Player"
      "AudioVideo"
    ];
  };
  slack = {
    name = "Slack";
    genericName = "Team Chat";
    scheme = "slack";
  };
  whatsapp = {
    name = "WhatsApp";
    genericName = "Messenger";
    scheme = "whatsapp";
  };
  discord = {
    name = "Discord";
    genericName = "Chat";
    scheme = "discord";
  };
  telegram = {
    name = "Telegram";
    genericName = "Messenger";
    scheme = "tg";
  };
}
