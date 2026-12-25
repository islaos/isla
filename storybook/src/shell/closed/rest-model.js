// The closed island's geometry: which parts the rest row shows for a state and its width, as RestForm, WorkspaceStrip, StatusGlyphs and InUseDots lay them out.
import { textWidth } from '../../pill/content/measure.js';

// glances/home/RestForm.qml:34-66, WorkspaceStrip.qml:20-21,
// StatusGlyphs.qml:16-19, InUseDots.qml:23-60.
export const restSpec = {
  height: 32,
  radius: 16,
  padLeft: 16,
  padLeftChip: 10,
  padRight: 16,
  gap: 8,
  chip: { size: 16, radius: 8, font: 11 },
  strip: { cell: 20, gap: 1, font: 13, lens: { response: 0.36, dampingFraction: 0.72, epsilon: 0.001 } },
  slot: 28,
  art: 20,
  status: { glyph: 13, spacing: 7 },
  dots: { lead: 4, dot: 6, gap: 4 },
  widthMs: 320,
};

// In-use tints (InUseDots.qml:69-84).
export const inUseTints = {
  recording: 'var(--isla-danger)',
  mic: 'var(--isla-attention)',
  camera: 'var(--isla-success)',
  screen: 'var(--isla-accent)',
};

// The status glyphs a state shows, in StatusGlyphs' order.
export function statusOf(state) {
  return [state.micMuted && 'micMuted', state.awake && 'awake', state.dnd && 'dnd', state.game && 'game'].filter(
    Boolean,
  );
}

export function stripWidth(count) {
  const s = restSpec.strip;
  return count * s.cell + (count - 1) * s.gap;
}

// The rest row's width for `state` ({form: 'minimal' | 'full', workspaces,
// media, inUse: [...], micMuted, awake, dnd, game}) in `family`.
export function restWidth(state, family, clock) {
  const s = restSpec;
  const full = state.form === 'full';
  const lead = full ? stripWidth(state.workspaces.length) + s.gap : s.chip.size + s.gap;
  const media = state.media ? 2 * s.slot : 0;
  const glyphs = statusOf(state).length;
  const status = glyphs ? s.gap + glyphs * s.status.glyph + (glyphs - 1) * s.status.spacing : 0;
  const dots = state.inUse?.length
    ? s.dots.lead + state.inUse.length * s.dots.dot + (state.inUse.length - 1) * s.dots.gap
    : 0;
  const clockW = textWidth(clock, { size: 14, weight: 700, family });
  return Math.ceil(s.padLeftChip + lead + media + clockW + status + dots + s.padRight);
}
