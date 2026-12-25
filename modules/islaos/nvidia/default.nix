# NVIDIA's own driver on an installed islaOS, one switch (`islaos.nvidia.enable`) that the installers write into local.nix.
{ config, lib, ... }:
{
  options.islaos.nvidia.enable = lib.mkEnableOption "NVIDIA's own driver in place of Mesa, for a GTX 16, RTX 20 or newer card that drives the screens";

  config = lib.mkIf config.islaos.nvidia.enable {
    # The image refuses unfree packages; this lets in the driver's and nothing else.
    nixpkgs.config.allowUnfreePredicate =
      pkg:
      lib.elem (lib.getName pkg) [
        "nvidia-x11"
        # The closed kernel module, for `hardware.nvidia.open = false`.
        "nvidia-kernel-modules"
        "nvidia-settings"
      ];
    services.xserver.videoDrivers = [ "nvidia" ];
    hardware.nvidia = {
      # The open kernel module, NVIDIA's own pick for these cards and the
      # only one the newest accept. It needs the GSP firmware.
      open = lib.mkDefault true;
      modesetting.enable = lib.mkDefault true;
      # Keeps the video memory over a suspend.
      powerManagement.enable = lib.mkDefault true;
      nvidiaSettings = lib.mkDefault false;
    };
  };
}
