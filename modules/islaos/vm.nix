# islaOS as a QEMU VM (nix run .#islaos-vm): the shared system on a qcow2 disk, 1920x1080, autologin into Hyprland with Isla, ssh on host port 2222 for tests, the same user as the installed system.
{ modulesPath, lib, ... }:
{
  imports = [ "${modulesPath}/virtualisation/qemu-vm.nix" ];

  config = {
    system.stateVersion = "26.05";
    networking.hostName = "islaos-vm";
    islaos.user = "isla";
    # The test machine logs in on its own, so scripts reach the desktop.
    islaos.greeter.enable = false;

    # A test machine: a known password, and sshd so a script can drive it
    # (islaos-vm ssh, ipc, shot).
    users.users.isla.initialPassword = "isla";
    users.users.root.initialPassword = "root";
    security.sudo.wheelNeedsPassword = false;
    services.openssh = {
      enable = true;
      settings.PasswordAuthentication = true;
    };

    virtualisation = {
      memorySize = 6144;
      cores = 4;
      diskSize = 8192;
      graphics = true;
      forwardPorts = [
        {
          from = "host";
          host.port = 2222;
          guest.port = 22;
        }
      ];
    };

    # Software rendering is the fallback when the host has no GL for
    # virtio-gpu (ISLAOS_VM_GL=0): Hyprland needs the switch to run on it.
    environment.sessionVariables = {
      WLR_RENDERER_ALLOW_SOFTWARE = "1";
      AQ_ALLOW_SOFTWARE = lib.mkDefault "1";
    };
  };
}
