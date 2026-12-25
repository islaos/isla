// Apps/Files/Drive stories: a Drive account backing up and backed up, signed out, offline, at its upload limit, a picture's backup in Properties, and the backup disk.
import { FilesStory, still } from '../FilesStory.jsx';

export default {
  title: 'Apps/Files/Drive',
  component: FilesStory,
  parameters: { isla: { end: 1 } },
  argTypes: { script: { table: { disable: true } }, interactive: { table: { disable: true } } },
};

const drive = { path: 'drive', mode: 'list' };

export const BackingUp = still(
  { ...drive, backup: 'running' },
  'Studio Drive listing while it backs up: the sidebar row carries the cloud-up mark in the accent.',
);
export const BackedUp = still({ ...drive, backup: 'done' }, 'Backed up: the mark settles to a quiet check.');
export const UploadLimit = still(
  { ...drive, backup: 'uploadLimit' },
  'The upload limit reached: the mark turns to an hourglass in warning.',
);
export const SignedOut = still(
  { ...drive, drive: 'signedOut' },
  'Signed out: what happened, that the files are safe, Reconnect, and what it means for the backup.',
);
export const Offline = still(
  { ...drive, drive: 'offline' },
  'Offline: Drive lists again when the internet is back; the backup waits.',
);
export const BackupInProperties = still(
  { selected: ['pier'], anchor: 'pier', backup: 'done', sheet: { kind: 'info', id: 'pier' } },
  'Properties of a picture names where it is backed up.',
);
export const BackupDisk = still(
  { path: 'usb', mode: 'list' },
  'The backup disk: its row says how much is free and offers Eject.',
);
