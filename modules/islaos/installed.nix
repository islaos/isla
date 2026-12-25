# islaOS as an installed system: the template `islaos-install` extends with the machine's disk labels, host name and user. Evaluates on its own so `nix build .#nixosConfigurations.islaos...` stays honest.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  # Null on a UEFI machine (systemd-boot), the GRUB disk on a legacy BIOS one.
  inherit (config.islaos) biosDisk;
in
{
  imports = [ ./nvidia ];

  options.islaos.biosDisk = lib.mkOption {
    type = lib.types.nullOr lib.types.str;
    default = null;
    example = "/dev/disk/by-id/ata-ExampleDisk_1234";
    description = "The disk whose boot sector gets GRUB on a machine that boots in legacy BIOS mode. Null on UEFI, which uses systemd-boot.";
  };

  config = {
    system.stateVersion = "26.05";
    networking.hostName = lib.mkDefault "islaos";
    islaos.user = lib.mkDefault "isla";

    # `islaos-install` labels the two partitions; Calamares' generated hardware-configuration.nix (by UUID) replaces these.
    fileSystems."/" = lib.mkDefault {
      device = "/dev/disk/by-label/islaos";
      fsType = "ext4";
    };
    # Only UEFI has an ESP. Under BIOS, /boot is part of / unless the generated
    # hardware-configuration.nix says otherwise.
    fileSystems."/boot" = lib.mkIf (biosDisk == null) (
      lib.mkDefault {
        device = "/dev/disk/by-label/ESP";
        fsType = "vfat";
        options = [ "umask=0077" ];
      }
    );
    boot = {
      loader = {
        systemd-boot.enable = biosDisk == null;
        efi.canTouchEfiVariables = biosDisk == null;
        grub = lib.mkIf (biosDisk != null) {
          enable = true;
          device = biosDisk;
          efiSupport = false;
          # An install alongside keeps the other system in the boot menu.
          useOSProber = lib.mkDefault true;
        };
      };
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
  };
}
