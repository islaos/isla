// The installer's steps in order, grouped as the rail shows them, and the glyph each one wears.
import { g } from '../../settings/parts/glyphs-extra.js';

export const disk = 0xf02ca;
export const usb = 0xf0553;
export const restart = 0xf0709;

export const steps = [
  { id: 'language', title: 'Language', group: 'Setup', glyph: g.translate },
  { id: 'keyboard', title: 'Keyboard', group: 'Setup', glyph: g.keyboard },
  { id: 'timezone', title: 'Time zone', group: 'Setup', glyph: g.mapMarker },
  { id: 'network', title: 'Network', group: 'Setup', glyph: g.wifi },
  { id: 'disk', title: 'Disk', group: 'Disk', glyph: disk },
  { id: 'partitions', title: 'Partitions', group: 'Disk', glyph: g.grid },
  { id: 'account', title: 'Account', group: 'You', glyph: g.account },
  { id: 'summary', title: 'Summary', group: 'Install', glyph: g.clipboard },
  { id: 'installing', title: 'Installing', group: 'Install', glyph: g.download },
];

export const order = [...steps.map((s) => s.id), 'done'];
export const indexOf = (id) => order.indexOf(id);
export const groups = ['Setup', 'Disk', 'You', 'Install'];

// The pages that carry the Back and Next footer (the rest own their buttons).
export const withFooter = new Set(order.slice(0, 8));
