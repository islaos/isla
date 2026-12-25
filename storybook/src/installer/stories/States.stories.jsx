// Installer/States stories: the other partitioning modes, the install in progress, and everything that can go wrong.
import { InstallerStory, typed } from '../InstallerStory.jsx';

export default {
  title: 'Installer/States',
  component: InstallerStory,
  parameters: { isla: { timeline: false } },
};

const at = (step, initial = {}, caption, extra = {}) => ({
  args: { phase: 'install', initial: { step, ...initial }, caption, ...extra },
});

export const PartitionsAlongside = {
  name: 'Partitions, alongside',
  ...at(
    'partitions',
    { mode: 'alongside', split: 160 },
    'Drag the handle or use the arrow keys to share the space. Windows keeps 214 GB and its files.',
  ),
};
export const PartitionsEncrypted = {
  name: 'Partitions, encrypted',
  ...at(
    'partitions',
    { crypt: true, passphrase: 'correct horse', fs: 'btrfs', swap: 8 },
    'File system, swap and optional encryption with a passphrase.',
  ),
};
export const PartitionsManual = {
  name: 'Partitions, manual',
  ...at(
    'partitions',
    { mode: 'manual', disk: 'sda' },
    'An empty disk: nothing is mounted yet, and the page says what is missing.',
  ),
};
export const PartitionsManualReady = {
  name: 'Partitions, manual, ready',
  ...at(
    'partitions',
    {
      mode: 'manual',
      disk: 'sda',
      sel: 'n2',
      manual: [
        { id: 'n1', name: 'EFI', fs: 'fat32', size: 0.5, mount: '/boot', fresh: true, format: true },
        { id: 'n2', name: 'islaOS', fs: 'btrfs', size: 200, mount: '/', fresh: true, format: true },
      ],
    },
    'A manual layout with / and /boot: Next is available.',
  ),
};
export const SummaryAlongside = {
  name: 'Summary, alongside',
  ...at('summary', { ...typed, mode: 'alongside', split: 160 }, 'Nothing is deleted, so there is nothing to confirm.'),
};
export const Installing = at('installing', { ...typed }, 'The four stages, a bar, and the log folded away.', {
  elapsed: 11,
});
export const InstallingLog = {
  name: 'Installing, log open',
  ...at('installing', { ...typed, logOpen: true }, 'The log, open.', { elapsed: 19 }),
};
export const InstallFailed = {
  name: 'Install failed',
  ...at('installing', { ...typed, failAt: 9 }, 'A failure stops on its stage, opens the log and offers Try again.', {
    elapsed: 12,
  }),
};
export const Done = at('done', { ...typed }, 'Restart now.');
export const DiskTooSmall = {
  name: 'Disk too small',
  ...at('disk', { hide: ['nvme0n1', 'sda'], disk: 'mmcblk0' }, 'Every disk is too small or in use.'),
};
export const DiskInUse = {
  name: 'Disk list with a disk too small',
  ...at('disk', { disk: 'sda' }, 'The tiny one and the install medium are listed but cannot be chosen.'),
};
