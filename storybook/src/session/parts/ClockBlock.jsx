// The clock the card opens on (shell/lock/form/ClockBlock.qml): 96 px bold digits, the date, and on the lock the weather line.
import { Glyph } from '../../pill/content/bits.jsx';
import { glyphs } from '../../kit/core/glyphs.js';
import spec from '../session.spec.json';

const { clock } = spec;

// `time`, `date`, `weather` (text, or empty for none).
export function ClockBlock({ time, date, weather = '' }) {
  return (
    <div style={{ display: 'grid', justifyItems: 'center', textAlign: 'center' }}>
      <div
        style={{
          fontSize: clock.digits,
          fontWeight: 700,
          lineHeight: 1,
          letterSpacing: `${clock.tracking}em`,
          fontVariantNumeric: 'tabular-nums',
          color: 'var(--isla-ink)',
        }}
      >
        {time}
      </div>
      <div style={{ paddingTop: clock.dateTop, fontSize: clock.date, color: 'var(--isla-inkDim)' }}>{date}</div>
      {weather ? (
        <div
          style={{
            paddingTop: clock.weatherTop,
            display: 'flex',
            alignItems: 'center',
            gap: 8,
            fontSize: clock.weather,
            color: 'var(--isla-inkDim)',
          }}
        >
          <Glyph code={glyphs.cloudy} size={14} color="var(--isla-inkDim)" />
          <span>{weather}</span>
        </div>
      ) : null}
    </div>
  );
}
