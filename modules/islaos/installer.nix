# The `islaos-install` command and the flake source it installs from (/etc/islaos/flake).
{ self, pkgs, ... }:
{
  # The flake the installed system's /etc/nixos/flake.nix points at.
  environment.etc."islaos/flake".source = self;

  environment.systemPackages = [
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
        parted
        util-linux
      ];
      text = builtins.readFile ./install.sh;
    })
  ];
}
