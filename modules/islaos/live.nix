# islaOS's live ISO: nixpkgs' installation-cd base (no GNOME or Plasma), the shared system on the `nixos` live user, the installer, and the flake's inputs on board so an install works offline.
{
  self,
  modulesPath,
  lib,
  pkgs,
  ...
}:
{
  imports = [
    "${modulesPath}/installer/cd-dvd/installation-cd-base.nix"
    ./installer.nix
  ];

  system.stateVersion = "26.05";
  networking.hostName = "islaos";
  # The installation device's own user is the live user: passwordless, in wheel.
  islaos.user = "nixos";
  isoImage.edition = "islaos";
  image.baseName = lib.mkForce "islaos";
  isoImage.volumeID = "ISLAOS";

  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];

  # NetworkManager is the network (Isla's Wi-Fi and VPN rows talk to it).
  networking.wireless.enable = lib.mkForce false;

  # Trim what the live image does not need.
  boot.loader.grub.memtest86.enable = lib.mkForce false;
  documentation.enable = lib.mkForce false;
  documentation.nixos.enable = lib.mkForce false;
  environment.defaultPackages = lib.mkForce [ pkgs.rsync ];

  # The sources the installed system evaluates from (the lock's inputs), so
  # `islaos-install` needs the network only for small derivations.
  system.extraDependencies = lib.attrValues (lib.filterAttrs (_: i: i ? outPath) self.inputs);

  # The live session greets with a hint on the tty.
  services.getty.helpLine = "islaOS live: the desktop is Isla; run `sudo islaos-install` to install.";
}
