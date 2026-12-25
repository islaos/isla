// The installer's state and the rules over it: what each step needs, the user name derived from the full name, the password strength.
import { diskById, diskIssue, espSize, minRoot } from './fixtures.js';
import { indexOf } from './steps.js';

export const initialState = {
  step: 'language',
  dir: 1,
  language: 'en-US',
  layout: 'us',
  zone: 'America/Sao_Paulo',
  region: 'Americas',
  zoneQuery: '',
  langQuery: '',
  wifi: null,
  wifiOn: true,
  wifiAsk: null,
  wifiPass: '',
  wifiError: false,
  disk: 'nvme0n1',
  mode: 'erase',
  fs: 'ext4',
  swap: 4,
  crypt: false,
  passphrase: '',
  split: 120,
  manual: null,
  wiped: [],
  hide: [],
  sel: null,
  fullName: '',
  user: '',
  userEdited: false,
  host: 'islaos',
  pass: '',
  pass2: '',
  consent: false,
  test: '',
  startedAt: null,
  attempt: 0,
  logOpen: false,
  failAt: null,
};

// The name a person types becomes a user name: ASCII lowercase, first word, no accents.
export function deriveUser(full) {
  const word = full.trim().split(/\s+/)[0] ?? '';
  const plain = word
    .normalize('NFD')
    .replace(/[̀-ͯ]/g, '')
    .toLowerCase()
    .replace(/[^a-z0-9_-]/g, '');
  return /^[a-z]/.test(plain) ? plain : '';
}

export const userError = (u) =>
  u && !/^[a-z][a-z0-9_-]*$/.test(u) ? 'Use lowercase letters, numbers, - and _, and start with a letter.' : null;
export const hostError = (h) => (!/^[a-z0-9][a-z0-9-]*$/.test(h) ? 'Use lowercase letters, numbers and -.' : null);

// 0 to 4: length, mixed case, digits, symbols; and the word for it.
export function strength(p) {
  if (!p) return { score: 0, word: '' };
  const score = Math.min(
    4,
    (p.length >= 8) +
      (p.length >= 12) +
      (/[a-z]/.test(p) && /[A-Z]/.test(p)) +
      (/\d/.test(p) && /[^a-zA-Z0-9]/.test(p)) || 1,
  );
  return { score, word: ['', 'Weak', 'Fair', 'Good', 'Strong'][score] };
}

// The free space of a manual layout, in GB.
export const freeOf = (disk, list) => Math.max(0, +(disk.size - list.reduce((n, p) => n + p.size, 0)).toFixed(2));

// What a manual layout still lacks.
export function manualIssues(list) {
  const root = list.find((p) => p.mount === '/');
  const esp = list.find((p) => p.mount === '/boot');
  const out = [];
  if (!root) out.push('Choose a partition for / (the system).');
  else if (root.size < minRoot) out.push(`/ needs at least ${minRoot} GB.`);
  else if (!['ext4', 'btrfs'].includes(root.fs)) out.push('/ must be ext4 or btrfs.');
  if (!esp) out.push('Choose an EFI partition for /boot.');
  else if (esp.fs !== 'fat32' || esp.size < espSize) out.push('/boot must be FAT32 and at least 512 MiB.');
  return out;
}

const accountIssue = (st) => {
  if (!st.fullName.trim()) return 'Enter your name.';
  if (!st.user || userError(st.user) || hostError(st.host)) return 'Check the user and host name.';
  if (!st.pass) return 'Choose a password.';
  return st.pass === st.pass2 ? null : 'The passwords do not match.';
};
const manualIssue = (st) => manualIssues(st.manual ?? [])[0] ?? null;
const cryptIssue = (st) => (st.crypt && st.passphrase.length < 4 ? 'Enter a passphrase for the encrypted disk.' : null);
const partitionsIssue = (st) => cryptIssue(st) ?? (st.mode === 'manual' ? manualIssue(st) : null);
const issues = {
  disk: (st) => (diskIssue(diskById(st.disk)) ? 'Choose a disk.' : null),
  partitions: partitionsIssue,
  account: accountIssue,
  summary: (st) => (st.mode === 'alongside' || st.consent ? null : 'Confirm the changes to continue.'),
};

// Why a step cannot go on yet, or null.
export const blocker = (st) => issues[st.step]?.(st) ?? null;

export const nextLabel = (st) =>
  st.step === 'summary' ? 'Install' : st.step === 'network' && !st.wifi ? 'Continue offline' : 'Next';
export const stepAfter = (id, by) =>
  ['language', 'keyboard', 'timezone', 'network', 'disk', 'partitions', 'account', 'summary', 'installing', 'done'][
    indexOf(id) + by
  ];

// The disk changes the chosen mode will write, as lines for the summary.
export function plan(st) {
  const d = diskById(st.disk);
  const fs = st.fs;
  const enc = st.crypt ? ' (encrypted)' : '';
  if (st.mode === 'erase')
    return {
      destructive: true,
      lines: [
        `Erase ${d.model} (${d.size} GB), ${d.parts.length} partitions`,
        `Create a 512 MiB EFI partition (FAT32) at /boot`,
        `Create a ${(d.size - 0.5 - st.swap).toFixed(1)} GB ${fs} partition at /${enc}`,
        ...(st.swap ? [`Create a ${st.swap} GB swap file`] : []),
      ],
    };
  if (st.mode === 'alongside')
    return {
      destructive: false,
      lines: [
        `Shrink Windows from 509 GB to ${509 - st.split} GB`,
        `Create a ${st.split} GB ${fs} partition at /${enc}`,
        'Keep the existing EFI partition, mounted at /boot',
        ...(st.swap ? [`Create a ${st.swap} GB swap file`] : []),
      ],
    };
  const list = st.manual ?? [];
  const made = list.filter((p) => p.fresh);
  return {
    destructive: st.wiped.length > 0 || made.some((p) => p.format),
    lines: [
      ...st.wiped.map((n) => `Delete the partition ${n}`),
      ...made.map((p) => `Create a ${p.size} GB ${p.fs} partition${p.mount ? ` at ${p.mount}` : ''}`),
      ...list.filter((p) => !p.fresh && p.mount).map((p) => `Keep ${p.name}, mounted at ${p.mount}`),
    ],
  };
}
