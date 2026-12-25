# The `islaos-install` command and the flake source it installs from (/etc/islaos/flake).
{ self, pkgs, ... }:
let
  nvidiaCheck = pkgs.writeShellApplication {
    name = "islaos-nvidia-check";
    runtimeInputs = [ pkgs.coreutils ];
    text = builtins.readFile ./nvidia/check.sh;
  };
  stableDisk = pkgs.writeShellApplication {
    name = "islaos-stable-disk";
    runtimeInputs = [ pkgs.coreutils ];
    text = builtins.readFile ./disk/stable.sh;
  };
in
{
  # The flake the installed system's /etc/nixos/flake.nix points at.
  environment.etc."islaos/flake".source = self;

  environment.systemPackages = [
    nvidiaCheck
    (pkgs.writeShellApplication {
      name = "islaos-install";
      runtimeInputs = with pkgs; [
        coreutils
        dosfstools
        e2fsprogs
        git
        gnused
        nix
        mkpasswd
        nixos-install-tools
        nvidiaCheck
        parted
        stableDisk
        util-linux
      ];
      text = builtins.readFile ./install.sh;
    })
  ];
}
