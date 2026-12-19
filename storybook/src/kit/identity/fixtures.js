// Fictional people and apps the identity stories share (the site is public, so no real names).
import { glyphs } from '../core/glyphs.js';

// Fictional people only (the site is public).
export const people = ['Ana Ribeiro', 'Tomas Vale', 'Iris Moreau', 'Kenji Ota', 'Lena Park', 'Design team'];

export const apps = [
  { id: 'files', name: 'Files', glyph: glyphs.folder, tone: 0 },
  { id: 'calendar', name: 'Calendar', glyph: glyphs.calendarToday, tone: 3 },
  { id: 'notes', name: 'Notes', glyph: glyphs.noteText, tone: 2 },
  { id: 'chat', name: 'Chat', glyph: glyphs.send, tone: 1 },
  { id: 'mail', name: 'Mail', glyph: glyphs.mail, tone: 4 },
];
