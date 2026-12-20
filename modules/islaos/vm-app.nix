# The `nix run .#islaos-vm` wrapper: vm-run.sh with its tools and the built VM's run script.
{ pkgs, vm }:
pkgs.writeShellApplication {
  name = "islaos-vm";
  runtimeInputs = [
    pkgs.socat
    pkgs.sshpass
    pkgs.openssh
    pkgs.imagemagick
    pkgs.coreutils
  ];
  runtimeEnv.ISLAOS_VM_BIN = "${vm}/bin/run-islaos-vm-vm";
  text = builtins.readFile ./vm-run.sh;
}
