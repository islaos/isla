# islaOS as an installed system: the template `islaos-install` extends with the machine's disk labels, host name and user. Evaluates on its own so `nix build .#nixosConfigurations.islaos...` stays honest.
{ lib, pkgs, ... }:
{
  system.stateVersion = "26.05";
  networking.hostName = lib.mkDefault "islaos";
  islaos.user = lib.mkDefault "isla";

  # `islaos-install` labels the two partitions; Calamares' generated hardware-configuration.nix (by UUID) replaces these.
  fileSystems."/" = lib.mkDefault {
    device = "/dev/disk/by-label/islaos";
    fsType = "ext4";
  };
  fileSystems."/boot" = lib.mkDefault {
    device = "/dev/disk/by-label/ESP";
    fsType = "vfat";
    options = [ "umask=0077" ];
  };
  boot = {
    loader.systemd-boot.enable = true;
    loader.efi.canTouchEfiVariables = true;
    initrd.availableKernelModules = [
      "ahci"
      "nvme"
      "xhci_pci"
      "usb_storage"
      "sd_mod"
      "virtio_pci"
      "virtio_blk"
    ];
  };
  hardware.enableRedistributableFirmware = true;
  hardware.graphics.enable = true;
  services.qemuGuest.enable = true;
  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];
  environment.systemPackages = [ pkgs.vim ];
}
