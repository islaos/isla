// The fictional disk every Files story browses: Home and its folders, a trip's pictures and videos, Documents, Downloads, the Trash and a Drive account, all invented.

const pic = (id, name, scene, ink, ago, at, extra = {}) => ({
  id,
  name,
  kind: 'image',
  size: 2_400_000 + name.length * 91_000,
  modified: { ago, at },
  photo: { scene, ink },
  px: [4032, 3024],
  ...extra,
});
const vid = (id, name, scene, ink, seconds, ago, at) => ({
  id,
  name,
  kind: 'video',
  size: seconds * 1_800_000,
  modified: { ago, at },
  photo: { scene, ink },
  px: [1920, 1080],
  duration: seconds,
});
const doc = (id, name, kind, size, ago, at) => ({ id, name, kind, size, modified: { ago, at } });
const dir = (id, name, items, ago, at) => ({ id, name, kind: 'folder', items, modified: { ago, at } });

export const home = '~';
export const trip = '~/Pictures/Trip to the coast';

// The trip: eight pictures and two videos, then a PDF and a note.
const tripItems = [
  pic('lighthouse', 'lighthouse.jpg', 'coast', ['#f6d7a7', '#e58f65', '#2b3a55'], 3, '18:42'),
  pic('harbour', 'harbour-morning.jpg', 'harbour', ['#cfe3f2', '#7ea6c9', '#2c4a63'], 3, '07:15'),
  pic('dunes', 'dunes.jpg', 'dunes', ['#f3dcb2', '#d9a066', '#8a5a3b'], 4, '16:03'),
  pic('pools', 'tide-pools.jpg', 'pools', ['#bfe5dc', '#4fa3a5', '#1f4e5a'], 4, '11:27'),
  pic('boats', 'fishing-boats.jpg', 'boats', ['#e9eef2', '#d0574b', '#30485e'], 5, '08:50', { px: [3024, 4032] }),
  pic('cliff', 'cliff-path.jpg', 'cliff', ['#d6e8c4', '#7aa65a', '#3d5a40'], 5, '14:11'),
  pic('pier', 'sunset-pier.jpg', 'pier', ['#ffc28a', '#c65b7c', '#3a2a4f'], 6, '19:36'),
  pic('market', 'fish-market.jpg', 'market', ['#f2e3c6', '#c98b4a', '#5b3f2e'], 6, '10:04'),
  vid('waves', 'waves.mp4', 'waves', ['#d9eef5', '#3f8fb5', '#173a52'], 47, 3, '18:55'),
  vid('ferry', 'ferry-ride.mp4', 'ferry', ['#e4ecf0', '#8fb0c4', '#33505f'], 132, 6, '09:20'),
  doc('route', 'route-map.pdf', 'pdf', 1_240_000, 8, '21:10'),
  doc('packing', 'packing-list.txt', 'text', 2_100, 9, '22:45'),
];

export const folders = {
  '~': [
    dir('desktop', 'Desktop', 4, 1, '17:30'),
    dir('documents', 'Documents', 6, 0, '09:12'),
    dir('downloads', 'Downloads', 3, 0, '08:41'),
    dir('music', 'Music', 212, 30, '12:00'),
    dir('pictures', 'Pictures', 3, 3, '18:42'),
    dir('projects', 'Projects', 9, 2, '15:20'),
    dir('videos', 'Videos', 5, 12, '20:15'),
    doc('notes', 'notes.txt', 'text', 4_800, 0, '08:02'),
  ],
  '~/Pictures': [
    dir('screenshots', 'Screenshots', 38, 0, '10:31'),
    dir('trip', 'Trip to the coast', tripItems.length, 3, '18:55'),
    dir('wallpapers', 'Wallpapers', 16, 40, '09:00'),
    pic('garden', 'garden-in-spring.jpg', 'cliff', ['#e6f0d0', '#9cc46e', '#44663a'], 180, '11:00'),
  ],
  [trip]: tripItems,
  '~/Documents': [
    dir('recipes', 'Recipes', 14, 20, '19:12'),
    dir('taxes', 'Taxes 2025', 7, 160, '10:40'),
    doc('budget', 'Household budget 2026.ods', 'spreadsheet', 48_000, 0, '09:12'),
    doc('lease', 'Lease agreement.pdf', 'pdf', 820_000, 45, '14:02'),
    doc('talk', 'Garden club talk.odp', 'presentation', 6_300_000, 7, '20:30'),
    doc('letter', 'Letter to the council.odt', 'document', 31_000, 2, '16:48'),
  ],
  '~/Downloads': [
    doc('manual', 'bike-manual.pdf', 'pdf', 5_600_000, 0, '08:41'),
    doc('fonts', 'font-pack.zip', 'archive', 38_000_000, 1, '13:22'),
    doc('setup', 'printer-setup.run', 'executable', 92_000_000, 4, '10:05'),
  ],
  '~/Videos': [],
  drive: [
    dir('shared', 'Shared with the studio', 24, 1, '12:40'),
    doc('invoices', 'Invoices 2026.ods', 'spreadsheet', 64_000, 0, '11:05'),
    doc('brief', 'Spring catalogue brief.odt', 'document', 41_000, 2, '15:30'),
    doc('deck', 'Open studio day.odp', 'presentation', 12_400_000, 5, '17:12'),
  ],
  usb: [dir('backup-2026', 'Backup 2026', 1_204, 0, '03:00'), dir('old-phone', 'Old phone', 3_410, 210, '18:20')],
  trash: [
    {
      ...pic('blurry', 'blurry-gull.jpg', 'coast', ['#dfe6ea', '#9aa9b4', '#4b5862'], 3, '18:40'),
      deleted: { ago: 1, at: '22:14' },
    },
    { ...doc('draft', 'old-draft.odt', 'document', 22_000, 30, '10:00'), deleted: { ago: 2, at: '09:30' } },
  ],
};

// Recent: what was opened lately, wherever it lives ("Used" in the date
// column).
export const recent = ['budget', 'lighthouse', 'manual', 'letter', 'waves', 'notes'];

// Sidebar places. Drives carry a free-space line; Drive accounts a backup.
export const places = {
  top: [
    { id: 'home', label: 'Home', glyph: 0xf02dc, path: '~' },
    { id: 'recent', label: 'Recent', glyph: 0xf0150, path: 'recent', droppable: false },
  ],
  folders: [
    { id: 'documents', label: 'Documents', glyph: 0xf0219, path: '~/Documents' },
    { id: 'downloads', label: 'Downloads', glyph: 0xf01da, path: '~/Downloads' },
    { id: 'pictures', label: 'Pictures', glyph: 0xf02e9, path: '~/Pictures' },
    { id: 'videos', label: 'Videos', glyph: 0xf0fce, path: '~/Videos' },
    { id: 'trip', label: 'Trip to the coast', glyph: 0xf024b, path: trip },
  ],
  drives: [
    { id: 'backup-disk', label: 'Backup disk', glyph: 0xf129e, path: 'usb', free: '1.2 TB free of 2 TB', eject: true },
    { id: 'trash', label: 'Trash', glyph: 0xf0a7a, path: 'trash' },
  ],
  cloud: [{ id: 'drive', label: 'Studio Drive', glyph: 0xf02b6, path: 'drive' }],
  devices: [{ id: 'scanner', label: 'Scanner', glyph: 0xf06ab, path: 'scanner', droppable: false }],
};

// Every item by id, from every folder.
export const byId = Object.fromEntries(
  Object.values(folders)
    .flat()
    .map((i) => [i.id, i]),
);

// Where each folder id leads.
export const pathOfFolder = {
  desktop: '~/Desktop',
  documents: '~/Documents',
  downloads: '~/Downloads',
  music: '~/Music',
  pictures: '~/Pictures',
  projects: '~/Projects',
  videos: '~/Videos',
  trip,
  screenshots: '~/Pictures/Screenshots',
  wallpapers: '~/Pictures/Wallpapers',
  recipes: '~/Documents/Recipes',
  taxes: '~/Documents/Taxes 2025',
};

// The crumbs of `path`: [{label, path}], Home first.
export function crumbsOf(path) {
  const special = { recent: 'Recent', trash: 'Trash', drive: 'Studio Drive', usb: 'Backup disk', scanner: 'Scanner' };
  if (special[path]) return [{ label: special[path], path }];
  const parts = path.split('/').slice(1);
  return [
    { label: 'Home', path: '~' },
    ...parts.map((p, i) => ({ label: p, path: ['~', ...parts.slice(0, i + 1)].join('/') })),
  ];
}

export const nameOfPath = (path) => crumbsOf(path).at(-1).label;
