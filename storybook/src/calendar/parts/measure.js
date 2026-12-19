// Text width on a canvas in the theme's font, so a pill can size itself to its words as Qt's TextMetrics does.
let ctx = null;

export function textWidth(text, size = 13, weight = 400, family = 'TeX Gyre Heros') {
  if (typeof document === 'undefined') return text.length * size * 0.55;
  ctx ??= document.createElement('canvas').getContext('2d');
  ctx.font = `${weight} ${size}px "${family}", Helvetica, Arial, sans-serif`;
  return Math.ceil(ctx.measureText(text).width);
}
