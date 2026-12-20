# islaOS's shared system: Hyprland with Isla as the desktop, one autologin user, networking, audio, Bluetooth, fonts and the tools Isla's apps expect. Live, VM and installed system all import it.
{ self, home-manager }:
{
  config,
  lib,
  pkgs,
  ...
}:
let
  user = config.islaos.user;
  # Isla's app links run google-chrome-stable (unfree, and not in the binary
  # cache); islaOS ships Chromium under that name.
  chrome = pkgs.writeShellScriptBin "google-chrome-stable" ''
    exec ${lib.getExe pkgs.chromium} "$@"
  '';
in
{
  imports = [
    home-manager.nixosModules.home-manager
    self.nixosModules.default
  ];

  options.islaos.user = lib.mkOption {
    type = lib.types.str;
    default = "isla";
    description = "The user that logs in on its own into the Isla desktop.";
  };

  config = {
    modules.isla.enable = true;
    programs.hyprland.enable = true;
    programs.dconf.enable = true;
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

    # The first login is the session: greetd starts Hyprland as the user,
    # and again after a logout.

    networking.networkmanager.enable = true;
    hardware.bluetooth.enable = true;
    services = {
      greetd = {
        enable = true;
        settings.default_session = {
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
    };
    # Isla's weather, calendar and Spotify glances read the network.
    time.timeZone = lib.mkDefault "UTC";
    i18n.defaultLocale = "en_US.UTF-8";

    fonts.packages = with pkgs; [
      inter
      noto-fonts
      noto-fonts-color-emoji
      nerd-fonts.symbols-only
      jetbrains-mono
    ];

    environment.systemPackages = [
      chrome
      pkgs.chromium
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
        modules.isla.enable = true;
        wayland.windowManager.hyprland = {
          enable = true;
          configType = "lua";
          # The system's Hyprland (programs.hyprland) is the one that runs.
          package = null;
          portalPackage = null;
          extraConfig = builtins.readFile ./hyprland.lua;
        };
      };
    };
  };
}
