# islaOS

NixOS, Hyprland and Isla as one system: a live and install ISO, and a QEMU
VM to try the real interface on a development machine. The modules live in
`modules/islaos/`.

|File|What|
|---|---|
|`system.nix`|the shared system: Hyprland, greetd (autologin on the live ISO and the VM, the login screen on an installed system), NetworkManager, PipeWire, Bluetooth, fonts, foot, Firefox, CUPS printing, and Home Manager with `modules.isla.enable`|
|`live.nix`, `installer.nix`, `install.sh`|the ISO and the `islaos-install` command (the TUI installer, kept as the fallback)|
|`calamares/`|the graphical installer: nixpkgs' Calamares with islaOS' branding, module confs and `islaos` install job|
|`installed.nix`|the installed-system template (`nixosConfigurations.islaos`)|
|`vm.nix`, `vm-run.sh`, `vm-app.nix`|the VM and the `islaos-vm` command|
|`hyprland.lua`|the base session config; Isla appends its own binds|
|`../greeter/`|the login screen: greetd's `default_session` (see below)|

## Build

```bash
nix build .#islaos-iso --max-jobs 2 --cores 6     # result/iso/islaos-*.iso
nix build .#nixosConfigurations.islaos-vm.config.system.build.vm
```

The Qt stack comes from Isla's public binary cache (`docs/qt.md`): without the
substituter and key configured, Nix would compile QtWebEngine for hours.
If `--dry-run` lists `qtwebengine` as "will be built", stop and fix the cache.

Measured at 0.9.0: the ISO is about 2.85 GiB (xz squashfs), over the
2 GiB-per-asset limit, so a release carries it in parts. It boots under UEFI
(OVMF, KVM, software video) to the Isla desktop in about 80 s.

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
user `nixos` into Hyprland with Isla: that is "Try islaOS". Wi-Fi is in
Isla's panel. To install (UEFI only), open the launcher and run **Install
islaOS** (`install-islaos`), or use the terminal installer below.

### The graphical installer (Calamares)

`install-islaos` starts nixpkgs' `calamares-nixos` as root through `pkexec`
(the live user is a wheel member and polkit allows it, as on nixpkgs'
graphical ISOs), passing `WAYLAND_DISPLAY` and `XDG_RUNTIME_DIR` through.
On a machine that did not boot in UEFI mode it shows a notification and stops.
Pages: Welcome (storage, RAM and internet requirements), Location (language
and time zone), Keyboard, Partitions, Account, Summary, Installing, Finished.
Calamares' own `partition` module (kpmcore) does the disk: erase, alongside,
manual, swap and LUKS. Nothing is partitioned by islaOS code.

`modules/islaos/calamares/` holds the whole customization and is built as the
`islaos-calamares` package, which `install-islaos` passes to Calamares with `-c`:

|Part|What|
|---|---|
|`config/settings.conf`|the sequence: welcome, locale, keyboard, partition, users, summary, then exec (UEFI guard, partition, mount, `islaos`, users, umount), finished|
|`config/modules/*.conf`|module settings: ext4 and btrfs, a 1 GiB ESP, swap choices, no root password|
|`branding/islaos/`|`branding.desc`, `stylesheet.qss` (Isla's dark tokens), the QML rail and navigation, the slideshow, the Isla mark and wordmark|
|`modules/islaos/`|the `islaos` Python job (`main.py`, `islaos_flake.py`)|

The `islaos` job is the Calamares twin of `install.sh`: it copies Isla's flake
to `<root>/etc/islaos/flake`, writes `/etc/nixos/flake.nix` (the same file
`install.sh` writes, with `hardware-configuration.nix` added) and `local.nix`
(host name, `islaos.user` and the full name, time zone, locale, keyboard), runs
`nixos-generate-config` for the hardware and filesystems (by UUID, with any
LUKS and btrfs settings), locks the flake and runs `nixos-install --flake`.
`installed.nix` declares its labelled filesystems with `mkDefault`, so the
generated ones win. The account password is set by Calamares' `users` job
after the install. The ISO closure has no `qtwebengine` (Calamares' webview
module is not built by nixpkgs' package).

### The terminal installer

Open a terminal (Super+Return):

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

1. Set `VERSION` (for example `0.9.0`) and merge it to `main`.
2. Tag and publish: `gh release create v0.9.0 --generate-notes`.
3. `.github/workflows/iso.yml` runs on the published release, builds
   `.#islaos-iso`, and attaches the ISO (split into `.iso.part-aa`, `-ab`, ...
   if it exceeds the 2 GiB asset limit), `SHA256SUMS` and `INSTALL.txt`.
   To rebuild an existing release, run the workflow by hand with its tag.

To use a downloaded release: `cat islaos-<version>-x86_64.iso.part-* >
islaos-<version>-x86_64.iso` (only when in parts), `sha256sum -c SHA256SUMS`,
then `sudo dd if=<iso> of=/dev/sdX bs=4M conv=fsync status=progress`.

## The login screen

An installed system boots to Isla's own login screen, a greetd greeter
written in QML (`shell/greeter.qml`, reusing the lock's card and password
form). `modules/greeter` makes greetd's `default_session` run
`isla-greeter-session` as the `greeter` user: a minimal Hyprland
(`modules/greeter/hyprland.lua`, no animations, the keyboard layout from
`services.xserver.xkb.layout`) that starts Quickshell on the greeter and
exits when it ends. The greeter talks to greetd over `$GREETD_SOCK`; on a
right password it launches `start-hyprland`, which ends the greeter.

- The live ISO and the VM set `islaos.greeter.enable = false` and keep the
  autologin (the live user has no password, so the live ISO has no lock
  screen either: PAM would refuse the empty password); `islaos.greeter.enable` is true on an installed system.
- Accounts come from `/etc/passwd` (uid 1000 and up with a real shell); with
  several, the name opens a list. The last user is remembered in
  `/var/cache/isla-greeter/last-user`.
- Power is one button with Sleep, Restart and Shut down; Restart and Shut
  down run the 10 s countdown, which takes the password form's place on the
  card (the clock, the user and the footer stay). The lock keeps its three
  buttons and shows the same countdown.
- The card floats at the centre over a baked, blurred picture of the default
  wallpaper (`modules/greeter/backdrop.png`, passed as
  `ISLA_GREETER_BACKDROP`; dark plain black without it): the greeter runs
  before any home folder is readable, so it follows neither the user's theme
  nor wallpaper.
- Try it without greetd: `tools/greeter/sandbox-greeter.sh` inside an
  `isla-sandbox` (the password `isla` signs in; power calls only log).

## Included and not included

Included: the whole Isla shell (pill, hub, launcher, settings, Files,
wallpaper, lock, polkit and Bluetooth agents), Hyprland, Firefox (the default
browser: `modules.isla.browser`, which Isla's links fall back to), foot (the
terminal of `xdg-terminal-exec`), btop, the usual home folders,
NetworkManager, PipeWire, Bluetooth, CUPS with driverless network printers
(found over mDNS), all redistributable firmware. The installer asks for the
time zone, language and keyboard layout and writes them to `local.nix`.

Not included: Google Chrome (unfree, not cached), a printer settings page in Isla (printers are added at http://localhost:631), NVIDIA's driver (the image
uses Mesa; on NVIDIA hardware add the driver in `local.nix`), any login
(WhatsApp, Slack, Spotify, calendar and mail accounts are the user's to add),
BIOS boot, secure boot. Disk encryption exists only in the graphical installer's guided erase flow.

## Install notes (tested)

The graphical installer was run start to finish twice at 0.9.0, in QEMU
(UEFI, KVM, blank disk, erase the disk), each time booting from the disk alone
to the login screen and the desktop:

- English, US keyboard, no encryption: 13 minutes.
- Brazilian Portuguese, BR keyboard, LUKS: 9 minutes; the passphrase is asked
  for at boot, and the login screen shows the full name and the layout.

Sound, Wi-Fi, Bluetooth and a real GPU cannot be tested in QEMU.


`islaos-install /dev/vda --user isla --host islaos` was run from the ISO in
QEMU (UEFI, KVM, blank 30G disk), then the machine rebooted from the disk
alone and reached the Isla desktop. The install does NOT run offline: it
fetched about 700 MiB from the binary caches (cache.nixos.org and the Isla
cache) and built a few hundred small derivations. The flake inputs
resolve offline (they are in the ISO store, nothing came from GitHub).

A new session starts on the default wallpaper; pick another with
Super+Shift+W, or `islaos-vm -- ipc isla-wallpaper shader tide Virtual-1`.
