# islaOS's shared system: Hyprland with Isla as the desktop, the user the greeter or the autologin starts, networking, audio, Bluetooth, fonts and the tools Isla's apps expect. Live, VM and installed system all import it.
{ self, home-manager }:
{
  config,
  lib,
  pkgs,
  ...
}:
let
  user = config.islaos.user;
  # The keyboard layout the installer picked, for Hyprland as well as the
  # console (services.xserver.xkb is only the setting, no X server runs).
  hyprlandConfig =
    builtins.replaceStrings
      [ ''kb_layout = "us"'' ]
      [ ''kb_layout = "${config.services.xserver.xkb.layout}"'' ]
      (builtins.readFile ./hyprland.lua);
in
{
  imports = [
    home-manager.nixosModules.home-manager
    self.nixosModules.default
    (import ../greeter { inherit self; })
  ];

  options.islaos.user = lib.mkOption {
    type = lib.types.str;
    default = "isla";
    description = "The user whose Isla desktop starts: after the greeter's password, or on its own where the greeter is off.";
  };

  config = {
    modules.isla.enable = true;
    programs = {
      hyprland.enable = true;
      dconf.enable = true;
      # The default browser (modules.isla.browser below).
      firefox.enable = true;
    };
    security.polkit.enable = true;
    nixpkgs.config.allowUnfree = false;

    users.users.${user} = {
      isNormalUser = true;
      extraGroups = [
        "wheel"
        "networkmanager"
        "video"
        "audio"
      ];
    };

    # Without the greeter (the live ISO and the VM, `islaos.greeter.enable
    # = false`) the first login is the session: greetd starts Hyprland as
    # the user, and again after a logout. With it, Isla's login screen
    # (../greeter) asks for the password first.

    networking.networkmanager.enable = true;
    hardware.bluetooth.enable = true;
    services = {
      greetd = {
        enable = true;
        settings.default_session = lib.mkIf (!config.islaos.greeter.enable) {
          inherit user;
          command = "${config.programs.hyprland.package}/bin/start-hyprland";
        };
      };
      pipewire = {
        enable = true;
        alsa.enable = true;
        pulse.enable = true;
      };
      upower.enable = true;
      power-profiles-daemon.enable = true;
      udisks2.enable = true;
      gvfs.enable = true;
      # Printers: CUPS with driverless (IPP Everywhere) network printers
      # found over mDNS.
      printing.enable = true;
      avahi = {
        enable = true;
        nssmdns4 = true;
      };
      # The installer's keyboard layout, for the console and Hyprland.
      xserver.xkb.layout = lib.mkDefault "us";
    };
    # The installer writes the machine's time zone, locale and layout into
    # local.nix; these are the defaults it offers.
    time.timeZone = lib.mkDefault "UTC";
    i18n.defaultLocale = lib.mkDefault "en_US.UTF-8";
    console.useXkbConfig = true;

    # The plain arrow, not Hyprland's own cursor: Hyprland and XWayland read
    # XCURSOR_* (pam_env sets them for the session greetd starts).
    environment.sessionVariables = {
      XCURSOR_THEME = "Adwaita";
      XCURSOR_SIZE = "24";
    };

    fonts.packages = with pkgs; [
      inter
      noto-fonts
      noto-fonts-color-emoji
      nerd-fonts.symbols-only
      jetbrains-mono
    ];

    environment.systemPackages = [
      pkgs.adwaita-icon-theme
      pkgs.foot
      pkgs.git
      pkgs.grim
      pkgs.wl-clipboard
    ];

    home-manager = {
      useGlobalPkgs = true;
      useUserPackages = true;
      sharedModules = [ self.homeManagerModules.default ];
      users.${user} = {
        home.stateVersion = lib.mkDefault config.system.stateVersion;
        # A first wallpaper in Isla's folder, so a new session is not black.
        home.file."Pictures/wallpapers/islaos.png".source = ../greeter/backdrop.png;
        modules.isla = {
          enable = true;
          browser = {
            command = "firefox";
            name = "Firefox";
            icon = "firefox";
          };
        };
        wayland.windowManager.hyprland = {
          enable = true;
          configType = "lua";
          # The system's Hyprland (programs.hyprland) is the one that runs.
          package = null;
          portalPackage = null;
          extraConfig = hyprlandConfig;
        };
      };
    };
  };
}
