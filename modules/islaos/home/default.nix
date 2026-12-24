# The home folder a new islaOS account starts with: the usual folders and a first wallpaper.
{
  # Documents, Downloads and the rest.
  xdg.userDirs = {
    enable = true;
    createDirectories = true;
  };
  # In Isla's wallpaper folder, so a new session is not black.
  home.file."Pictures/wallpapers/islaos.png".source = ../../greeter/backdrop.png;
}
