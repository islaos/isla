// The playing mark: three bars over a shaded cover that move with story time while music plays and rest low when paused (spotify/kit/Bars.qml).

// `time` the story clock; `playing`; `size` the box; `color` the bars.
export function Equalizer({ time, playing = true, size = 16, color = 'var(--isla-accent)' }) {
  const bar = Math.max(2, Math.round(size / 6));
  const heightAt = (i) => {
    if (!playing) return size * (0.28 + i * 0.08);
    const wave = 0.5 + 0.5 * Math.sin(time * (7.3 + i * 2.1) + i * 1.9) * Math.cos(time * (3.1 + i) + i);
    return size * (0.22 + 0.78 * Math.abs(wave));
  };
  return (
    <span
      aria-hidden="true"
      data-probe="equalizer"
      style={{ display: 'inline-flex', alignItems: 'flex-end', gap: bar * 0.7, height: size, flex: 'none' }}
    >
      {[0, 1, 2].map((i) => (
        <span key={i} style={{ width: bar, height: heightAt(i), borderRadius: bar / 2, background: color }} />
      ))}
    </span>
  );
}
