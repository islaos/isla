// The hub's top row: PanelHeader (the time, the weather and a caption line) and StatusButtons (network, volume with its ring, bluetooth).
import { CircleButton } from '../../../kit/buttons/CircleButton.jsx';
import { glyphs } from '../../../kit/core/glyphs.js';
import { Glyph } from '../../../pill/content/bits.jsx';

// PanelHeader.qml:16-75: the time 30 bold at -0.5 tracking; the weather
// glyph and temperature 17 inkDim, 5 apart, 12 right of the time, on its
// baseline; under it (1 apart) a 13 inkDim line, 220 wide, that names the
// hovered status button, else the date.
export function Header({ now, caption }) {
  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: 1 }}>
      <div style={{ display: 'flex', alignItems: 'baseline', gap: 12 }}>
        <span
          style={{
            fontSize: 30,
            fontWeight: 700,
            letterSpacing: -0.5,
            lineHeight: '34px',
            fontVariantNumeric: 'tabular-nums',
          }}
        >
          {now.clock}
        </span>
        <span
          style={{
            display: 'flex',
            alignItems: 'baseline',
            gap: 5,
            color: 'var(--isla-inkDim)',
            fontSize: 17,
            fontVariantNumeric: 'tabular-nums',
          }}
        >
          <Glyph code={now.skyGlyph} size={17} color="var(--isla-inkDim)" style={{ alignSelf: 'center' }} />
          {now.weather}
        </span>
      </div>
      <span
        aria-live="polite"
        style={{
          width: 220,
          fontSize: 13,
          lineHeight: '16px',
          color: 'var(--isla-inkDim)',
          whiteSpace: 'nowrap',
          overflow: 'hidden',
          textOverflow: 'ellipsis',
        }}
      >
        {caption ?? now.date}
      </span>
    </div>
  );
}

export const statusCaptions = (s) => [
  s.wifi ? 'Network: Home 5G' : 'Network: off',
  s.muted ? 'Volume muted' : `Volume ${Math.round(s.volume * 100)}%`,
  s.bluetooth ? 'Bluetooth: Headphones' : 'Bluetooth off',
];

const volumeGlyph = (s) =>
  s.muted
    ? glyphs.volumeOff
    : s.volume > 0.66
      ? glyphs.volumeHigh
      : s.volume > 0.33
        ? glyphs.volumeMedium
        : glyphs.volumeLow;

// StatusButtons.qml:27-75: three 40 circles 8 apart; network and bluetooth
// on the accent while on, volume with its level ring (none when muted).
// `status` {wifi, volume, muted, bluetooth}; `onHover(index | -1)`;
// `onToggle(key)`; `onVolume(delta)` for the wheel (VolumeWheel.qml).
export function StatusButtons({ status, onHover, onToggle, onVolume, focusIndex = -1, bind = () => ({}) }) {
  const caption = statusCaptions(status);
  const hover = (i) => ({
    onPointerEnter: () => onHover?.(i),
    onPointerLeave: () => onHover?.(-1),
    onFocus: () => onHover?.(i),
    onBlur: () => onHover?.(-1),
  });
  const wheel = (e) => onVolume?.(e.deltaY < 0 ? 0.05 : -0.05);
  return (
    <div role="toolbar" aria-label="Status" style={{ display: 'flex', gap: 8 }}>
      <CircleButton
        glyph={status.wifi ? glyphs.wifi : glyphs.wifiOff}
        label={caption[0]}
        variant={status.wifi ? 'on' : 'default'}
        forced={focusIndex === 0 ? { focus: true } : undefined}
        onPress={() => onToggle?.('wifi')}
        {...hover(0)}
        {...bind(0)}
      />
      <CircleButton
        glyph={volumeGlyph(status)}
        label={caption[1]}
        level={status.muted ? undefined : status.volume}
        forced={focusIndex === 1 ? { focus: true } : undefined}
        onPress={() => onToggle?.('muted')}
        onWheel={wheel}
        {...hover(1)}
        {...bind(1)}
      />
      <CircleButton
        glyph={status.bluetooth ? glyphs.bluetooth : glyphs.bluetoothOff}
        label={caption[2]}
        variant={status.bluetooth ? 'on' : 'default'}
        forced={focusIndex === 2 ? { focus: true } : undefined}
        onPress={() => onToggle?.('bluetooth')}
        {...hover(2)}
        {...bind(2)}
      />
    </div>
  );
}
