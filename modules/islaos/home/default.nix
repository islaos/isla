# What a new islaOS account starts with: the usual folders, a first wallpaper and the default terminal.
{ pkgs, ... }:
{
  # foot runs the terminal apps, and btop is what the System glance opens.
  xdg.terminal-exec = {
    enable = true;
    settings.default = [ "foot.desktop" ];
  };
  home.packages = [ pkgs.btop ];
  # Documents, Downloads and the rest.
  xdg.userDirs = {
    enable = true;
    createDirectories = true;
  };
  # In Isla's wallpaper folder, so a new session is not black.
  home.file."Pictures/wallpapers/islaos.png".source = ../../greeter/backdrop.png;
}
