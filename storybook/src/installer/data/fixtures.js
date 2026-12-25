// Fictional machine and choices the installer mock shows (the site is public, so no real brands).
export const languages = [
  { id: 'en-US', name: 'English', local: 'English (United States)' },
  { id: 'pt-BR', name: 'Portuguese', local: 'Português (Brasil)' },
  { id: 'es-ES', name: 'Spanish', local: 'Español' },
  { id: 'fr-FR', name: 'French', local: 'Français' },
  { id: 'de-DE', name: 'German', local: 'Deutsch' },
  { id: 'it-IT', name: 'Italian', local: 'Italiano' },
  { id: 'nl-NL', name: 'Dutch', local: 'Nederlands' },
  { id: 'pl-PL', name: 'Polish', local: 'Polski' },
  { id: 'tr-TR', name: 'Turkish', local: 'Türkçe' },
  { id: 'ja-JP', name: 'Japanese', local: '日本語' },
  { id: 'ko-KR', name: 'Korean', local: '한국어' },
  { id: 'zh-CN', name: 'Chinese', local: '简体中文' },
];

export const layouts = [
  { id: 'us', name: 'English (US)', detail: 'QWERTY' },
  { id: 'uk', name: 'English (UK)', detail: 'QWERTY' },
  { id: 'br', name: 'Portuguese (Brazil)', detail: 'ABNT2' },
  { id: 'pt', name: 'Portuguese (Portugal)', detail: 'QWERTY' },
  { id: 'es', name: 'Spanish', detail: 'QWERTY' },
  { id: 'fr', name: 'French', detail: 'AZERTY' },
  { id: 'de', name: 'German', detail: 'QWERTZ' },
  { id: 'it', name: 'Italian', detail: 'QWERTY' },
  { id: 'dvorak', name: 'English (Dvorak)', detail: 'Dvorak' },
  { id: 'colemak', name: 'English (Colemak)', detail: 'Colemak' },
];

export const regions = ['Americas', 'Europe', 'Africa', 'Asia', 'Oceania'];
export const zones = [
  { id: 'America/Sao_Paulo', city: 'São Paulo', region: 'Americas', off: -3 },
  { id: 'America/New_York', city: 'New York', region: 'Americas', off: -5 },
  { id: 'America/Chicago', city: 'Chicago', region: 'Americas', off: -6 },
  { id: 'America/Los_Angeles', city: 'Los Angeles', region: 'Americas', off: -8 },
  { id: 'America/Mexico_City', city: 'Mexico City', region: 'Americas', off: -6 },
  { id: 'America/Bogota', city: 'Bogotá', region: 'Americas', off: -5 },
  { id: 'Europe/London', city: 'London', region: 'Europe', off: 0 },
  { id: 'Europe/Lisbon', city: 'Lisbon', region: 'Europe', off: 0 },
  { id: 'Europe/Berlin', city: 'Berlin', region: 'Europe', off: 1 },
  { id: 'Europe/Madrid', city: 'Madrid', region: 'Europe', off: 1 },
  { id: 'Europe/Istanbul', city: 'Istanbul', region: 'Europe', off: 3 },
  { id: 'Africa/Lagos', city: 'Lagos', region: 'Africa', off: 1 },
  { id: 'Africa/Nairobi', city: 'Nairobi', region: 'Africa', off: 3 },
  { id: 'Africa/Johannesburg', city: 'Johannesburg', region: 'Africa', off: 2 },
  { id: 'Asia/Dubai', city: 'Dubai', region: 'Asia', off: 4 },
  { id: 'Asia/Kolkata', city: 'Kolkata', region: 'Asia', off: 5.5 },
  { id: 'Asia/Shanghai', city: 'Shanghai', region: 'Asia', off: 8 },
  { id: 'Asia/Tokyo', city: 'Tokyo', region: 'Asia', off: 9 },
  { id: 'Asia/Seoul', city: 'Seoul', region: 'Asia', off: 9 },
  { id: 'Australia/Sydney', city: 'Sydney', region: 'Oceania', off: 10 },
  { id: 'Pacific/Auckland', city: 'Auckland', region: 'Oceania', off: 12 },
];

// signal 0..3; secure networks ask for a password (the mock accepts lantern-42).
export const networks = [
  { id: 'Lantern Cafe', signal: 3, secure: true },
  { id: 'Home 5G', signal: 3, secure: true },
  { id: 'Guest', signal: 2, secure: false },
  { id: 'Studio-2.4', signal: 1, secure: true },
  { id: 'Corner Books', signal: 1, secure: false },
];

// Disks: `parts` are sizes in GB, `used` what the system on the partition holds.
export const disks = [
  {
    id: 'nvme0n1',
    model: 'Northwind NVMe',
    size: 512,
    bus: 'NVMe SSD',
    note: 'Windows and 2 other partitions',
    resizable: true,
    parts: [
      { id: 'p1', name: 'EFI', fs: 'fat32', size: 0.5, mount: '/boot' },
      { id: 'p2', name: 'Windows', fs: 'ntfs', size: 509, used: 214 },
      { id: 'p3', name: 'Recovery', fs: 'ntfs', size: 2.5 },
    ],
  },
  { id: 'sda', model: 'Harbor SATA', size: 256, bus: 'SATA SSD', note: 'Empty', parts: [] },
  { id: 'sdb', model: 'Pocket USB', size: 64, bus: 'USB', note: 'islaOS live medium, in use', busy: true, parts: [] },
  { id: 'mmcblk0', model: 'Tiny eMMC', size: 16, bus: 'eMMC', note: 'Empty', parts: [] },
];

export const minRoot = 20;
export const espSize = 0.5;
export const diskById = (id) => disks.find((d) => d.id === id) ?? disks[0];
export const diskIssue = (d) =>
  d.busy ? 'In use as the install medium' : d.size < minRoot + espSize ? `Too small, islaOS needs ${minRoot} GB` : null;
