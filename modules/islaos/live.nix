# islaOS's live ISO: nixpkgs' installation-cd base (no GNOME or Plasma), the shared system on the `nixos` live user, the installer, and the flake's inputs on board so an install works offline.
{
  self,
  modulesPath,
  lib,
  pkgs,
  ...
}:
let
  version = lib.fileContents (self + "/VERSION");
in
{
  imports = [
    "${modulesPath}/installer/cd-dvd/installation-cd-base.nix"
    ./installer.nix
    ./calamares
  ];

  system = {
    stateVersion = "26.05";
    # The release version (the VERSION file) labels the system.
    nixos.label = "islaos-${version}";
  };
  networking.hostName = "islaos";
  # The installation device's own user is the live user: passwordless, in wheel.
  islaos.user = "nixos";
  # The live user has no password: it logs in on its own, with no login screen.
  islaos.greeter.enable = false;
  # Nor a lock screen: PAM refuses an empty password, so a lock (Super+L or
  # the idle one) would leave the live session with no way back in.
  home-manager.users.nixos.modules.isla.lock.enable = false;
  isoImage = {
    edition = "islaos";
    volumeID = "ISLAOS";
    # xz at the largest dictionary: the release asset limit is 2 GiB per file.
    squashfsCompression = "xz -Xdict-size 100%";
  };
  # The release version (the VERSION file) names the ISO.
  image.baseName = lib.mkForce "islaos-${version}-x86_64";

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
  services.getty.helpLine = "islaOS live: the desktop is Isla; open Install islaOS from the launcher, or run `sudo islaos-install`.";
}
