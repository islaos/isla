// The install in four stages and the log lines it prints, timed in mock seconds (the real run takes about ten minutes).
export const stages = [
  { id: 'partition', title: 'Partitioning the disk', done: 'Disk partitioned', length: 4 },
  { id: 'copy', title: 'Copying system files', done: 'System files copied', length: 14 },
  { id: 'configure', title: 'Configuring your system', done: 'System configured', length: 5 },
  { id: 'boot', title: 'Installing the bootloader', done: 'Bootloader installed', length: 3 },
];
export const total = stages.reduce((n, s) => n + s.length, 0);

export const lines = (disk, host) => [
  [0.2, `parted -s ${disk} -- mklabel gpt mkpart ESP fat32 1MiB 513MiB`],
  [1.6, `mkfs.fat -F 32 -n ESP ${disk}p1`],
  [2.6, `mkfs.ext4 -F -L islaos ${disk}p2`],
  [4.4, 'copying islaos flake to /mnt/etc/islaos/flake'],
  [6, 'copying path /nix/store/4kq1-isla-shell to /mnt'],
  [9, 'copying path /nix/store/c7m2-hyprland-0.55 to /mnt'],
  [12.5, 'copying path /nix/store/zr0d-chromium-139 to /mnt'],
  [16, 'copying path /nix/store/m1ab-pipewire-1.4 to /mnt'],
  [18.4, `building the configuration for ${host}`],
  [20, 'setting up /etc'],
  [21.5, 'creating the user and its home'],
  [23, 'installing the systemd-boot loader on /boot'],
  [25.4, 'Installed. Remove the install medium and restart.'],
];

// Where the install stands at `elapsed` seconds: the stage, its fraction and the whole, or a failure at `failAt` seconds.
export function progressOf(elapsed, failAt = null) {
  const failed = failAt !== null && elapsed >= failAt;
  const t = Math.min(elapsed, failed ? failAt : total);
  let from = 0;
  let stage = 0;
  for (let i = 0; i < stages.length; i += 1) {
    if (t >= from + stages[i].length && i < stages.length - 1) from += stages[i].length;
    else {
      stage = i;
      break;
    }
  }
  return { t, stage, failed, finished: !failed && elapsed >= total, fraction: t / total, left: Math.max(0, total - t) };
}
