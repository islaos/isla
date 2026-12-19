// The bar under every story: play or pause story time, scrub it, slow it down, and copy a link frozen on the current frame.
import { clock, useClock } from './clock.js';

const rates = [0.1, 0.25, 0.5, 1];

const bar = {
  display: 'flex',
  alignItems: 'center',
  gap: 10,
  padding: '8px 12px',
  font: '12px ui-monospace, monospace',
  color: '#c8c8d0',
  background: '#141418',
  borderTop: '1px solid #2a2a32',
};

const button = {
  font: 'inherit',
  color: 'inherit',
  background: '#24242c',
  border: '1px solid #34343e',
  borderRadius: 6,
  padding: '3px 8px',
  cursor: 'pointer',
};

// The story's URL with `islaTime` set to the frame on screen.
function frozenLink(time) {
  const url = new URL(window.top.location.href);
  const globals = (url.searchParams.get('globals') ?? '').split(';').filter((g) => g && !g.startsWith('islaTime:'));
  url.searchParams.set('globals', [...globals, `islaTime:${time.toFixed(3)}`].join(';'));
  return url.toString();
}

export function Timeline({ end }) {
  const { time, playing, rate, end: seen } = useClock();
  const span = Math.max(end, seen, 1);
  return (
    <div style={bar}>
      <button type="button" style={button} onClick={playing ? clock.pause : clock.play}>
        {playing ? 'pause' : 'play'}
      </button>
      <button type="button" style={button} onClick={() => clock.seek(0)}>
        start
      </button>
      <input
        type="range"
        min={0}
        max={span}
        step={1 / 240}
        value={Math.min(time, span)}
        onChange={(e) => clock.seek(Number(e.target.value))}
        style={{ flex: 1 }}
        aria-label="Story time"
      />
      <span style={{ minWidth: 64, textAlign: 'right' }}>{time.toFixed(3)} s</span>
      <select value={rate} onChange={(e) => clock.rate(Number(e.target.value))} style={button} aria-label="Speed">
        {rates.map((r) => (
          <option key={r} value={r}>
            {r}x
          </option>
        ))}
      </select>
      <button type="button" style={button} onClick={() => navigator.clipboard?.writeText(frozenLink(time))}>
        copy frame link
      </button>
    </div>
  );
}
