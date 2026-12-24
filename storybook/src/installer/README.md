# islaOS installer (mock)

A Storybook mock of the v1 graphical installer of islaOS.

There is no QML and no Nix. It fixes the flow, the copy, the states and the numbers in `installer.spec.json` so the real thing can be built against it.

Stories: `Installer/Boot`, `Installer/Steps`, `Installer/States`, and the clickable `Installer/Flow` (Interactive, with a `scenario` control: normal, small-disk, install-fails).

## The flow

1. Welcome (boot choice). "Try islaOS" enters the live desktop and writes nothing. "Install islaOS" starts the installer.
2. Live desktop. "Install islaOS" stays reachable: it is the first launcher result, and a pinned card sits in the corner. Both open the installer.
3. Steps, in the rail, in four groups: Setup (Language, Keyboard, Time zone, Network), Disk (Disk, Partitions), You (Account), Install (Summary, Installing). Then Done.
4. Done: "Restart now".

Keys: Left/Right choose on Welcome, Enter is Next, Escape is Back, arrows move in lists, Enter on a list row picks it. Finished steps in the rail can be clicked to go back. The rail is locked while installing.

## Rules the pages follow

- Network is optional. Next is never blocked by it.
- Disk: the live medium and disks under 20 GB are shown but not selectable, with the reason. If every disk is excluded the page is the "no usable disk" state.
- Partitions has three modes. Erase (default) shows a red warning and a before/after bar. Install alongside has a draggable (and arrow-key) split bar with minimums for both sides. Manual is a table editor: create, delete, reset, mount point (/ and /boot ESP required), ext4 or btrfs, optional swap, optional encryption with a passphrase. Next stays disabled and the page says what is missing.
- Account: full name, user name derived from it (editable), host name, password and confirmation with a strength hint.
- Summary lists every choice and every change to the disk. Install stays disabled until the "I understand" switch is on, shown only when the disk is changed.
- Installing: stages partitioning, copying, configuring, bootloader, with a log fold. On failure it stops on the stage, opens the log and offers Try again and Back to the summary.

## What the real implementation must do

- Install on UEFI and on legacy BIOS (`/sys/firmware/efi` tells which): systemd-boot on UEFI, GRUB on the disk's boot sector under BIOS.
- Probe disks with `lsblk -J` and partitions with `parted`/`sfdisk` JSON. Exclude the device holding the live medium. Minimum size 20 GB.
- Partitioning (UEFI; BIOS takes a BIOS boot partition and an unencrypted /boot): GPT, 512 MiB FAT32 ESP at /boot, root ext4 or btrfs, swap as a swap file. LUKS2 on root when encryption is on; the passphrase never reaches the log.
- Alongside: shrink the chosen filesystem first (ntfsresize, resize2fs), then create the new partitions. Refuse when the source is not clean.
- Install by the `install.sh` stages (partition, copy, configure, bootloader) and stream its output to the log fold. Map each stage to a progress band.
- Offline: the mock lets the install proceed without a network. The real flow must ship everything in the medium's store (see open questions).
- Nothing is written before the Summary confirmation. Try islaOS must mount nothing on the target disk.
- Live session entry points: a launcher entry and a pinned card that start the same installer, and a persistent live-session hint.
- Language, keyboard and time zone chosen here are applied to the installed system and to the installer itself live.

<!-- pages:start -->

## Small folders

- `boot/`: The first screen after boot and the live desktop.
- `data/`: Steps, fixtures, state rules, the manual partition model, the install log and the copy.
- `parts/`: The installer's shared pieces: stage, rail, page frame, lists and disk bars.
- `steps/`: One page per step, with the partitioning modes.
- `stories/`: The Boot, Steps, States and Flow stories.

## Files

- `InstallWindow.jsx`: The installer window: the rail and the page of the current step, with Enter and Escape for Next and Back.
- `Installer.jsx`: The whole installer as one interactive mock: boot choice, the live desktop, the install window and the restart.
- `InstallerStory.jsx`: The wrapper every installer story shares: the Installer on its stage and a caption under it.
- `use-installer.js`: The installer's state machine: the phase, the answers, the clock and the moves between steps.

<!-- pages:end -->
