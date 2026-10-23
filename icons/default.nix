# The "Isla" icon theme: Isla's own drawings of the apps it shows most,
# over Adwaita for everything else. One directory per style, each with a
# 48-unit master for 24 px and up and an 18-unit master with a larger glyph
# for the tray and menus (8-23 px). Drawn from one glyph registry in the
# isla-mocks gallery (generate.py), with Simple Icons' CC0 brand paths.
{
  lib,
  runCommand,
  style,
}:
let
  # Other names the same apps go by: desktop ids, Flatpak ids, the Chrome
  # web app entries (webapp-<slug>) and the names Isla's own buttons use.
  aliases = {
    # Isla's own icon, the notch on a Laguna tile.
    isla = [ ];
    "google-chrome" = [ "google-chrome-stable" ];
    spotify = [
      "spotify-client"
      "com.spotify.Client"
    ];
    slack = [ "com.slack.Slack" ];
    discord = [ "com.discordapp.Discord" ];
    telegram = [
      "org.telegram.desktop"
      "telegram-desktop"
    ];
    vscode = [
      "code"
      "visual-studio-code"
      "com.visualstudio.code"
    ];
    "com.mitchellh.ghostty" = [ "ghostty" ];
    "org.gnome.Nautilus" = [
      "nautilus"
      "system-file-manager"
      # Isla Files' own desktop entry (packages/isla-files).
      "isla-files"
    ];
    steam = [ "com.valvesoftware.Steam" ];
    solaar = [ ];
    obsidian = [ "md.obsidian.Obsidian" ];
    firefox = [ "org.mozilla.firefox" ];
    thunderbird = [ "org.mozilla.Thunderbird" ];
    paseo = [
      "paseo-desktop"
      "webapp-paseo"
    ];
    chatgpt = [ "webapp-chatgpt" ];
    gemini = [ "webapp-gemini" ];
    "youtube-music" = [ "webapp-youtube-music" ];
    x = [ "webapp-x" ];
    instagram = [ "webapp-instagram" ];
    soundcloud = [ "webapp-soundcloud" ];
    keychron = [ "webapp-keychron" ];
    zed = [ "dev.zed.Zed" ];
    sunshine = [ "dev.lizardbyte.app.Sunshine" ];
    # norduserd names its tray icon by state: blue connected, and black,
    # gray or white (by desktop) disconnected.
    nordvpn = [ "nordvpn-tray-blue" ];
    "nordvpn-disconnected" = [
      "nordvpn-tray-black"
      "nordvpn-tray-gray"
      "nordvpn-tray-white"
    ];
  };

  links = lib.concatStrings (
    lib.mapAttrsToList (
      icon: names:
      lib.concatMapStrings (name: ''
        ln -s "${icon}.svg" "$theme/scalable/apps/${name}.svg"
        ln -s "${icon}.svg" "$theme/18x18/apps/${name}.svg"
      '') names
    ) aliases
  );
in
runCommand "isla-icon-theme-${style}" { } ''
  theme=$out/share/icons/Isla
  mkdir -p "$theme/scalable/apps" "$theme/18x18/apps"
  cp ${./${style}/scalable}/*.svg "$theme/scalable/apps/"
  cp ${./${style}/small}/*.svg "$theme/18x18/apps/"
  # The white glyphs again as isla-mono-<icon>, whatever the style: the
  # island's app dock draws them on its own dark buttons.
  for f in ${./mono/scalable}/*.svg; do cp "$f" "$theme/scalable/apps/isla-mono-''${f##*/}"; done
  for f in ${./mono/small}/*.svg; do cp "$f" "$theme/18x18/apps/isla-mono-''${f##*/}"; done
  ${links}
  cat > "$theme/index.theme" <<'EOF'
  [Icon Theme]
  Name=Isla
  Comment=Isla's app icons over Adwaita
  Inherits=Adwaita,hicolor
  Directories=18x18/apps,scalable/apps

  [18x18/apps]
  Size=18
  MinSize=8
  MaxSize=23
  Type=Scalable
  Context=Applications

  [scalable/apps]
  Size=48
  MinSize=24
  MaxSize=512
  Type=Scalable
  Context=Applications
  EOF
''
