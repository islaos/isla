// The open view: shell/glances/media/NowPlayingCard.qml (420 x 240, r34), its head, now playing box and foot each revealed in turn.
import spec from '../pill.spec.json';
import { revealStyle } from '../motion/tween.js';
import { Artwork, Glyph, glyphs } from './bits.jsx';

const card = spec.states.open.layout;
const label = (size, weight = 400, color = 'var(--isla-ink)') => ({
  fontSize: size,
  fontWeight: weight,
  color,
  lineHeight: 1.2,
  whiteSpace: 'nowrap',
  overflow: 'hidden',
  textOverflow: 'ellipsis',
});
const center = { display: 'flex', alignItems: 'center', justifyContent: 'center', flex: 'none' };

// CardHead.qml: 48 tall, padding 0 4; the 40 badge in accentTint with its
// 19 px glyph, the titles at x 56, the 28 chevron disc that folds the card.
function CardHead({ title, sub, onFold }) {
  const h = card.head;
  return (
    <div style={{ height: h.height, padding: '0 4px', display: 'flex', alignItems: 'center', gap: 12 }}>
      <div
        style={{
          ...center,
          width: h.badge,
          height: h.badge,
          borderRadius: h.badge / 2,
          background: 'var(--isla-accentTint)',
        }}
      >
        <Glyph code={glyphs.nowPlaying} size={h.glyph} color="var(--isla-accent)" />
      </div>
      <div style={{ display: 'flex', flexDirection: 'column', gap: 2, minWidth: 0, flex: 1 }}>
        <span style={label(h.title, 700)}>{title}</span>
        <span style={label(h.sub, 400, 'var(--isla-inkDim)')}>{sub}</span>
      </div>
      <button
        type="button"
        aria-label="Close"
        onClick={onFold}
        className="isla-pill-press"
        style={{
          ...center,
          width: h.chevron,
          height: h.chevron,
          borderRadius: h.chevron / 2,
          border: 0,
          padding: 0,
          background: 'var(--isla-fill)',
          cursor: 'pointer',
        }}
      >
        <Glyph code={glyphs.chevronUp} size={16} color="var(--isla-inkDim)" />
      </button>
    </div>
  );
}

// MediaBox.qml: 106 tall on raised, r22; the 56 art at (12, 10), titles,
// the transport 14 from the right, and the progress row at the bottom.
function MediaBox({ title, artist, elapsed, length, fraction }) {
  const m = card.mediaBox;
  const time = {
    ...label(11, 400, 'var(--isla-inkDim)'),
    width: 38,
    fontVariantNumeric: 'tabular-nums',
    position: 'absolute',
    top: 78,
    lineHeight: '18px',
  };
  return (
    <div style={{ position: 'relative', height: m.height, borderRadius: m.radius, background: 'var(--isla-raised)' }}>
      <Artwork size={m.art} radius={m.artRadius} style={{ position: 'absolute', left: 12, top: 10 }} />
      <div
        style={{
          position: 'absolute',
          left: 80,
          top: 10,
          height: m.art,
          right: 14 + 30 + 4 + 40 + 4 + 30 + 12,
          display: 'flex',
          flexDirection: 'column',
          justifyContent: 'center',
          gap: 2,
        }}
      >
        <span style={label(m.title, 700)}>{title}</span>
        <span style={label(m.artist, 400, 'var(--isla-inkDim)')}>{artist}</span>
      </div>
      <div
        style={{
          position: 'absolute',
          right: m.rightMargin,
          top: 10,
          height: m.art,
          display: 'flex',
          alignItems: 'center',
          gap: 4,
        }}
      >
        <div style={{ ...center, width: m.skip, height: 34 }}>
          <Glyph code={glyphs.previous} size={17} />
        </div>
        <div
          style={{ ...center, width: m.play, height: m.play, borderRadius: m.play / 2, background: 'var(--isla-fill)' }}
        >
          <Glyph code={glyphs.pause} size={17} />
        </div>
        <div style={{ ...center, width: m.skip, height: 34 }}>
          <Glyph code={glyphs.next} size={17} />
        </div>
      </div>
      <span style={{ ...time, left: 12 }}>{elapsed}</span>
      <span style={{ ...time, right: 14, textAlign: 'right' }}>{length}</span>
      <div
        style={{
          position: 'absolute',
          left: 54,
          right: 14 + 38 + 4,
          top: 85,
          height: 4,
          borderRadius: 3,
          background: 'var(--isla-fillPress)',
        }}
      >
        <div
          style={{ width: `max(4px, ${fraction * 100}%)`, height: 4, borderRadius: 3, background: 'var(--isla-ink)' }}
        />
      </div>
    </div>
  );
}

// Foot.qml: 40 tall on raised, r20; the icons from x 16 (shuffle, repeat
// 16 px in inkDim, 8 apart, then the bare 30 wide like button) and the
// note 14 from the right.
function Foot({ note }) {
  const f = card.foot;
  return (
    <div
      style={{
        position: 'relative',
        height: f.height,
        borderRadius: f.radius,
        background: 'var(--isla-raised)',
        display: 'flex',
        alignItems: 'center',
        paddingLeft: f.x,
        paddingRight: f.rightMargin,
        gap: 8,
      }}
    >
      <Glyph code={glyphs.shuffle} size={f.icon} color="var(--isla-inkDim)" />
      <Glyph code={glyphs.repeat} size={f.icon} color="var(--isla-inkDim)" />
      <div style={{ ...center, width: 30, height: 34 }}>
        <Glyph code={glyphs.heart} size={17} />
      </div>
      <span style={{ ...label(f.note, 400, 'var(--isla-inkDim)'), marginLeft: 'auto' }}>{note}</span>
    </div>
  );
}

// CardBody.qml: padding 14 12 12, 10 between sections; each section a
// Reveal from 0.97 (Section.qml) at its own `progress`.
export function NowPlayingCard({ progress, content, onFold }) {
  const { fromScale, blurMax } = spec.card.section;
  const sections = [
    <CardHead key="head" title="Now playing" sub={`Spotify, ${content.device}`} onFold={onFold} />,
    <MediaBox key="box" {...content} />,
    <Foot key="foot" note={content.upNext ? `Up next: ${content.upNext}` : ''} />,
  ];
  return (
    <div
      data-probe="now-playing-card"
      style={{
        width: spec.states.open.body.width,
        padding: `${card.padding.top}px ${card.padding.x}px ${card.padding.bottom}px`,
        display: 'flex',
        flexDirection: 'column',
        gap: card.sectionGap,
        boxSizing: 'border-box',
      }}
    >
      {sections.map((section, i) => (
        <div key={section.key} style={revealStyle(progress[i], fromScale, blurMax)}>
          {section}
        </div>
      ))}
    </div>
  );
}
