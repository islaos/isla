// Text widths measured with the theme's font, and the rows' implicit sizes built from them, so the springs get numeric targets as Qt's layouts give.
import spec from '../pill.spec.json';

let context = null;

// The advance width of `text` at `size` px and `weight`, in `family`.
export function textWidth(text, { size = 14, weight = 400, family = 'TeX Gyre Heros' } = {}) {
  if (typeof document === 'undefined') return text.length * size * 0.55;
  context ??= document.createElement('canvas').getContext('2d');
  context.font = `${weight} ${size}px "${family}", Helvetica, Arial, sans-serif`;
  return context.measureText(text).width;
}

// NotificationRow.qml:34-41 and its Row: x 10, then face, text column,
// "now" and the life ring 12 apart, then 16 on the right. The column is the
// wider of its two lines, each name or body elided at 300 px.
function notificationSize(content, family) {
  const n = spec.states.notification.layout;
  const summary = Math.min(n.textMax, textWidth(content.summary, { size: n.summary.size, weight: 700, family }));
  const app = content.app ? n.app.gap + textWidth(content.app, { size: n.app.size, family }) : 0;
  const body = Math.min(n.textMax, textWidth(content.body, { size: n.body.size, family }));
  const column = Math.max(summary + app, body);
  const now = n.now.leftPadding + textWidth('now', { size: n.now.size, family });
  const line = n.face + n.gap + column + n.gap + now + n.gap + n.lifeRing.size;
  const row = spec.states.notification.body;
  return { w: n.paddingLeft + line + n.paddingRight, h: row.height, r: row.radius, column, now };
}

// Everything the sizes depend on, for one set of content strings.
export function measure(content, family) {
  return {
    clock: textWidth(content.clock, { size: 14, weight: 700, family }),
    notification: notificationSize(content, family),
  };
}
