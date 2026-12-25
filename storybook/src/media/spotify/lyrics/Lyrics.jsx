// The lyrics view (lyrics/LyricsView.qml): a header beside the flying cover, synced lines that follow the song with the current one in ink, an instrumental break as three filling dots, and a seek row at the foot.
import { CircleButton } from '../../../kit/buttons/CircleButton.jsx';
import { glyphs } from '../../../kit/core/glyphs.js';
import { EmptyState } from '../../../kit/feedback/EmptyState.jsx';
import { prefersReducedMotion } from '../../../kit/core/use-track.js';
import { changesOf } from '../../../pill/motion/deck.js';
import { ease } from '../../../pill/motion/tween.js';
import { Section } from '../../../shell/hub/parts/Section.jsx';
import { tracks } from '../../data/catalog.js';
import { lineAt, lineProgress, lyrics } from '../../data/lyrics.js';
import { Scrubber } from '../../parts/Scrubber.jsx';
import { PlayButton } from '../../parts/Transport.jsx';
import { elapsedAt, spotifySpec } from '../spotify-model.js';

export const lyricsSpec = { line: 30, gap: 10, text: 22, anchor: 124, follow: 0.45, fade: 56, top: 76, height: 306 };

// Three dots that fill one after another through the break.
function Dots({ k, current, line }) {
  return (
    <span style={{ display: 'inline-flex', gap: 8, height: line, alignItems: 'center' }}>
      {[0, 1, 2].map((i) => {
        const fill = current ? Math.max(0, Math.min(1, k * 3 - i)) : 0;
        return (
          <span
            key={i}
            style={{
              width: 9,
              height: 9,
              borderRadius: 5,
              background: 'var(--isla-ink)',
              opacity: 0.25 + 0.75 * fill,
              transform: `scale(${0.8 + 0.2 * fill})`,
            }}
          />
        );
      })}
    </span>
  );
}

// The column's offset: the current line rides to the anchor over 450 ms
// OutCubic, timed from the line's own start, so a scrub lands exact.
function offsetAt(lines, i, elapsed, spec) {
  const pitch = spec.line + spec.gap;
  if (i < 0) return spec.anchor;
  const to = spec.anchor - i * pitch;
  if (i === 0 || prefersReducedMotion()) return to;
  const k = ease.outCubic(Math.min(1, (elapsed - lines[i].at) / spec.follow));
  return to + pitch * (1 - k);
}

// The synced column; `spec` ({line, gap, text, weight, anchor, follow,
// fade, padX}) sizes it, so YouTube Music's side panel reuses it smaller.
export function Lines({ lines, elapsed, onSeek, spec = lyricsSpec }) {
  const i = lineAt(lines, elapsed);
  const k = lineProgress(lines, i, elapsed);
  const y = offsetAt(lines, i, elapsed, spec);
  const f = spec.fade;
  return (
    <div
      style={{
        position: 'absolute',
        inset: 0,
        overflow: 'hidden',
        maskImage: `linear-gradient(transparent, #000 ${f}px, #000 calc(100% - ${f}px), transparent)`,
      }}
    >
      <ol
        aria-label="Lyrics"
        style={{
          listStyle: 'none',
          margin: 0,
          padding: `0 ${spec.padX ?? 24}px`,
          transform: `translateY(${y}px)`,
          display: 'grid',
          rowGap: spec.gap,
        }}
      >
        {lines.map((line, n) => {
          const now = n === i;
          const color = now ? 'var(--isla-ink)' : n < i ? 'var(--isla-inkFaint)' : 'var(--isla-inkDim)';
          return (
            <li key={line.at} aria-current={now ? 'true' : undefined}>
              <button
                type="button"
                onClick={() => onSeek?.(line.at)}
                aria-label={`${line.text || 'Instrumental'}, play from here`}
                style={{
                  all: 'unset',
                  cursor: 'pointer',
                  display: 'block',
                  height: spec.line,
                  fontSize: spec.text,
                  lineHeight: `${spec.line}px`,
                  fontWeight: spec.weight ?? 700,
                  letterSpacing: spec.text > 18 ? -0.3 : 0,
                  color,
                  whiteSpace: 'nowrap',
                  overflow: 'hidden',
                  textOverflow: 'ellipsis',
                  maxWidth: '100%',
                }}
              >
                {line.text || <Dots k={k} current={now} line={spec.line} />}
              </button>
            </li>
          );
        })}
      </ol>
    </div>
  );
}

// `history`, `time`, `state`, `width`; `on` ({close, seek, toggle}).
export function Lyrics({ history, time, state, width, on = {} }) {
  const s = spotifySpec;
  const open = changesOf(history, (st) => st.view === 'lyrics');
  const track = tracks[state.track];
  const lines = lyrics[state.track];
  const elapsed = elapsedAt(state, time);
  return (
    <div style={{ position: 'absolute', top: 0, left: (width - s.width) / 2, width: s.width, height: s.lyrics.height }}>
      <Section
        changes={open}
        time={time}
        delay={90}
        x={76}
        y={12}
        width={s.width - 76 - 16}
        height={44}
        origin="left"
        fromScale={0.97}
      >
        <div style={{ display: 'flex', alignItems: 'center', gap: 10, height: 44 }}>
          <div style={{ flex: 1, minWidth: 0 }}>
            <div style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
              <h2
                style={{
                  margin: 0,
                  fontSize: 15,
                  fontWeight: 700,
                  lineHeight: '20px',
                  whiteSpace: 'nowrap',
                  overflow: 'hidden',
                  textOverflow: 'ellipsis',
                }}
              >
                {track.title}
              </h2>
              {lines ? (
                <span
                  style={{
                    height: 20,
                    padding: '0 8px',
                    borderRadius: 10,
                    background: 'var(--isla-accentTint)',
                    color: 'var(--isla-accent)',
                    fontSize: 11,
                    fontWeight: 700,
                    display: 'inline-flex',
                    alignItems: 'center',
                    flex: 'none',
                  }}
                >
                  Synced
                </span>
              ) : null}
            </div>
            <div style={{ fontSize: 12.5, color: 'var(--isla-inkDim)' }}>{track.artist}</div>
          </div>
          <CircleButton
            glyph={glyphs.chevronDown}
            label="Back to the player"
            size={34}
            variant="quiet"
            onPress={on.close}
          />
        </div>
      </Section>
      <Section
        changes={open}
        time={time}
        delay={150}
        x={0}
        y={lyricsSpec.top}
        width={s.width}
        height={lyricsSpec.height}
        origin="top"
        fromScale={0.98}
      >
        {lines ? (
          <Lines lines={lines} elapsed={elapsed} onSeek={on.seek} />
        ) : (
          <div style={{ height: '100%', display: 'grid', placeItems: 'center' }}>
            <EmptyState
              glyph={glyphs.music}
              title="No lyrics for this song"
              body="Lyrics show here when the song has them. The player still works as usual."
            />
          </div>
        )}
      </Section>
      <Section
        changes={open}
        time={time}
        delay={200}
        x={16}
        y={392}
        width={s.width - 32}
        height={52}
        origin="bottom"
        fromScale={0.97}
      >
        <div style={{ display: 'flex', alignItems: 'center', gap: 12, height: 52 }}>
          <PlayButton playing={state.playing} onPress={on.toggle} size={40} />
          <div style={{ flex: 1 }}>
            <Scrubber elapsed={elapsed} length={track.length} onSeek={on.seek} label={`Seek in ${track.title}`} />
          </div>
        </div>
      </Section>
    </div>
  );
}
