// The toast a files action leaves behind, and how it names what it touched.
import { clock } from '../../clock/clock.js';
import { glyphs } from '../../kit/core/glyphs.js';
import { itemOf } from '../data/files-state.js';
import { countOf } from '../data/format.js';

export const toastOf = (text, glyph = glyphs.check, tone = 'success', undo = false) => ({
  toast: { text, glyph, tone, undo, at: clock.get().time },
});

export const nameList = (st, ids) => (ids.length === 1 ? itemOf(st, ids[0]).name : countOf(ids.length));
