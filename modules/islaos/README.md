# islaOS

islaOS is NixOS, Hyprland and Isla as one system, built as a live install ISO and a QEMU VM.

`system.nix` is shared by the three systems in `default.nix`: `live.nix` (the ISO), `vm.nix` and `installed.nix`. The terminal installer (`install.sh`) and the graphical one (`calamares/`) both write a flake that extends `installed.nix`, so a change to what an install writes goes in both.

- Building, the VM, installing and releasing: [`docs/islaos/islaos.md`](../../docs/islaos/islaos.md)
- The login screen: [`modules/greeter`](../greeter)

<!-- pages:start -->

## Modules

- [`calamares/`](calamares/README.md): The graphical installer of the islaOS live ISO: Calamares with Isla's look and an islaOS install job.

## Small folders

- `audio/`: islaOS's audio: PipeWire for every client, with the realtime priority it asks RTKit for.
- `disk/`: The `islaos-stable-disk` command: the name of a disk that stays put when disks are reordered.
- `home/`: What a new islaOS account starts with: the usual folders, a first wallpaper and the default terminal.
- `nvidia/`: NVIDIA's own driver on an installed islaOS, one switch (`islaos.nvidia.enable`) that the installers write into local.nix.

## Files

- `default.nix`: islaOS's flake outputs: the live system and its ISO, the VM and the installed-system template (docs/islaos/islaos.md).
- `hyprland.lua`: islaOS's base Hyprland session: input, look and the few binds Isla's own (modules/hyprland.lua) does not bring.
- `install.sh`: islaos-install DISK [--user NAME] [--host NAME]: wipe DISK (GPT and ext4 root, with a 512 MiB ESP on UEFI or a 1 MiB BIOS boot partition on legacy BIOS), ask the password, time zone, language and keyboard, write /etc/nixos/flake.nix and run nixos-install.
- `installed.nix`: islaOS as an installed system: the template `islaos-install` extends with the machine's disk labels, host name and user.
- `installer.nix`: The `islaos-install` command and the flake source it installs from (/etc/islaos/flake).
- `live.nix`: islaOS's live ISO: nixpkgs' installation-cd base (no GNOME or Plasma), the shared system on the `nixos` live user, the installer, and the flake's inputs on board so an install works offline.
- `system.nix`: islaOS's shared system: Hyprland with Isla as the desktop, the user the greeter or the autologin starts, networking, audio, Bluetooth, fonts and the tools Isla's apps expect.
- `vm-app.nix`: The `nix run .#islaos-vm` wrapper: vm-run.sh with its tools and the built VM's run script.
- `vm-run.sh`: islaos-vm: start, drive and photograph the islaOS VM.
- `vm.nix`: islaOS as a QEMU VM (nix run .#islaos-vm): the shared system on a qcow2 disk, 1920x1080, autologin into Hyprland with Isla, ssh on host port 2222 for tests, the same user as the installed system.

<!-- pages:end -->
