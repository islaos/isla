# islaOS

NixOS, Hyprland and Isla as one system: a live and install ISO, and a QEMU
VM to try the real interface on a development machine. The modules live in
`modules/islaos/`.

|File|What|
|---|---|
|`system.nix`|the shared system: Hyprland, greetd autologin, NetworkManager, PipeWire, Bluetooth, fonts, foot, Firefox, CUPS printing, and Home Manager with `modules.isla.enable`|
|`live.nix`, `installer.nix`, `install.sh`|the ISO and the `islaos-install` command|
|`installed.nix`|the installed-system template (`nixosConfigurations.islaos`)|
|`vm.nix`, `vm-run.sh`, `vm-app.nix`|the VM and the `islaos-vm` command|
|`hyprland.lua`|the base session config; Isla appends its own binds|

## Build

```bash
nix build .#islaos-iso --max-jobs 2 --cores 6     # result/iso/islaos-*.iso
nix build .#nixosConfigurations.islaos-vm.config.system.build.vm
```

The Qt stack comes from the Isla binary cache (`docs/qt.md`): without the
substituter and key configured, Nix would compile QtWebEngine for hours.
If `--dry-run` lists `qtwebengine` as "will be built", stop and fix the cache.

Measured: the ISO is 2.85 GiB (3064233984 bytes), built in about 7 min on top of a warm VM build (VM alone: 7 min 18 s cold). The ISO boots under UEFI (OVMF) to the Isla desktop in under 90 s.

## The VM

```bash
nix run .#islaos-vm                 # a window (gtk, virgl), autologin into Isla
nix run .#islaos-vm -- headless     # no window; log in $ISLAOS_VM_DIR/qemu.log
nix run .#islaos-vm -- wait         # poll until Quickshell answers IPC
nix run .#islaos-vm -- shot out.png   # grim in the guest
nix run .#islaos-vm -- ipc isla toggleLauncher   # qs -c isla ipc call ...
nix run .#islaos-vm -- key super-i  # key injection through the QEMU monitor
nix run .#islaos-vm -- ssh uname -a # user isla, password isla, host port 2222
nix run .#islaos-vm -- stop
```

State (disk, monitor socket) is in `$ISLAOS_VM_DIR`, default `/tmp/islaos-vm`;
delete it for a fresh disk. The screen is 1920x1080 on virtio-gpu. Without GL
on the host, `ISLAOS_VM_GL=0` uses software rendering (slow). `/dev/kvm` is
used when present.

## The ISO and installing

Write it to a USB stick (`dd`) or boot it in a VM (UEFI). It logs the live
user `nixos` into Hyprland with Isla; Wi-Fi is in Isla's panel. To install
(UEFI only), open a terminal (Super+Return):

```bash
sudo islaos-install /dev/nvme0n1 --user alice --host mybox
```

It lists the disk, asks you to retype its path, asks for the user's
password, then makes a GPT (512 MiB ESP and an ext4 root labelled `islaos`),
copies Isla's flake to `/etc/islaos/flake`, writes `/etc/nixos/flake.nix`
and `local.nix`, and runs `nixos-install`. The flake's inputs are on the
ISO, so the install needs the network only for small derivations. Rebuild
later with `sudo nixos-rebuild switch --flake /etc/nixos#islaos`.

## Releasing

The `VERSION` file at the repo root is the version source of truth: the flake
reads it into the ISO's file name (`islaos-<version>-x86_64.iso`) and the
system label. To cut a release:

1. Set `VERSION` (for example `1.0.0`) and merge it to `main`.
2. Tag and publish: `gh release create v1.0.0 --generate-notes`.
3. `.github/workflows/iso.yml` runs on the published release, builds
   `.#islaos-iso`, and attaches the ISO (split into `.iso.part-aa`, `-ab`, ...
   if it exceeds the 2 GiB asset limit), `SHA256SUMS` and `INSTALL.txt`.
   To rebuild an existing release, run the workflow by hand with its tag.

To use a downloaded release: `cat islaos-v1.0.0-x86_64.iso.part-* >
islaos-v1.0.0-x86_64.iso` (only when in parts), `sha256sum -c SHA256SUMS`,
then `sudo dd if=<iso> of=/dev/sdX bs=4M conv=fsync status=progress`.

## Included and not included

Included: the whole Isla shell (pill, hub, launcher, settings, Files,
wallpaper, lock, polkit and Bluetooth agents), Hyprland, Firefox (the default
browser: `modules.isla.browser`, which Isla's links fall back to), foot,
NetworkManager, PipeWire, Bluetooth, CUPS with driverless network printers
(found over mDNS), all redistributable firmware. The installer asks for the
time zone, language and keyboard layout and writes them to `local.nix`.

Not included: Google Chrome (unfree, not cached), a printer settings page in Isla (printers are added at http://localhost:631), NVIDIA's driver (the image
uses Mesa; on NVIDIA hardware add the driver in `local.nix`), any login
(WhatsApp, Slack, Spotify, calendar and mail accounts are the user's to add),
BIOS boot, disk encryption, a graphical installer, secure boot.

## Install notes (tested)

`islaos-install /dev/vda --user isla --host islaos` was run from the ISO in
QEMU (UEFI, KVM, blank 30G disk), then the machine rebooted from the disk
alone and reached the Isla desktop. The install does NOT run offline: it
fetched about 700 MiB from the binary caches (cache.nixos.org and the Isla
cache) and built a few hundred small derivations. The flake inputs
resolve offline (they are in the ISO store, nothing came from GitHub).

The wallpaper is black until one is picked (Super+Shift+W), for example
`islaos-vm -- ipc isla-wallpaper shader tide Virtual-1`.
