// The island at the top of the screen: IslaShape sized by PillMotion's springs, its shadows, and the pager or the open card inside the clipped body.
import { useMemo } from 'react';
import { useIslaTheme } from '../theme/IslaTheme.jsx';
import { IslaShape, clampedRadius } from './IslaShape.jsx';
import { measure } from './content/measure.js';
import { NowPlayingCard } from './content/NowPlayingCard.jsx';
import { HomeRow, NotificationRow } from './content/Rows.jsx';
import { pageLook } from './motion/deck.js';
import { frameAt } from './motion/frame.js';
import { revealStyle } from './motion/tween.js';
import spec from './pill.spec.json';

const press = '.isla-pill-press:focus-visible{outline:2px solid var(--isla-accent);outline-offset:2px}';

// IslandShadow.qml: the open shadow fades in with openness, the rest one
// (visible in light only) fades out; both trace the body's rectangle.
function Shadows({ x, w, h, r, openness }) {
  const { openShadow: o, restShadow: s } = spec.shape;
  const base = { position: 'absolute', left: x, top: 0, width: w, height: h, borderRadius: r };
  return (
    <>
      <div style={{ ...base, opacity: openness, boxShadow: `0 ${o.offsetY}px ${o.blur}px var(--isla-shadow)` }} />
      <div
        style={{ ...base, opacity: 1 - openness, boxShadow: `0 ${s.offsetY}px ${s.blur}px var(--isla-restShadow)` }}
      />
    </>
  );
}

// One glance page, centred in the body and moved by its distance from the
// pager's position (GlancePage.qml:70-82).
function Page({ row, d, travel, W, H, children }) {
  const look = pageLook(d, travel);
  if (look.opacity <= 0.001) return null;
  return (
    <div
      style={{
        position: 'absolute',
        left: Math.round((W - row.w) / 2 + look.dx),
        top: Math.round((H - row.h) / 2),
        width: row.w,
        height: row.h,
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'center',
        opacity: look.opacity,
        transform: `scale(${look.scale})`,
        filter: look.blur > 0.05 ? `blur(${look.blur.toFixed(2)}px)` : undefined,
        zIndex: 100 - Math.round(Math.abs(d) * 10),
      }}
    >
      {children}
    </div>
  );
}

function Pager({ frame, content, time, W, H }) {
  const travel = frame.shape.w * spec.pager.travel;
  return (
    <div
      style={{
        position: 'absolute',
        inset: 0,
        transformOrigin: 'center',
        ...revealStyle(frame.pagerReveal, spec.pager.reveal.fromScale, spec.pager.reveal.blurMax),
      }}
    >
      {frame.rows.map((row, i) => (
        <Page key={row.key} row={row} d={i - frame.position} travel={travel} W={W} H={H}>
          {row.key === 'home' ? (
            <HomeRow clock={content.clock} slot={row.media} time={time} />
          ) : (
            <NotificationRow
              summary={content.summary}
              app={content.app}
              body={content.body}
              remaining={frame.remaining}
            />
          )}
        </Page>
      ))}
    </div>
  );
}

// `history`/`time` from useHistory; `pairs` from pairsWith; `onPress` makes
// the body a button (the Interactive story), `onFold` closes the card.
export function Pill({
  history,
  time,
  content,
  pairs,
  shoulder = spec.shape.shoulder,
  restRadius = 16,
  onPress,
  onFold,
}) {
  const { fonts } = useIslaTheme();
  const key = `${content.clock}|${content.summary}|${content.app}|${content.body}`;
  // Measured again only when a string or the font changes.
  const metrics = useMemo(() => measure(content, fonts.font), [key, fonts.font]);
  const frame = frameAt(history, time, { metrics, pairs, restRadius });
  const { w, h, r } = frame.body;
  const width = w + 2 * shoulder;
  const showCard = frame.cardReveal.some((p) => p > 0.001);
  const button =
    onPress && !showCard
      ? {
          role: 'button',
          tabIndex: 0,
          'aria-label': 'Isla island',
          onClick: onPress,
          onKeyDown: (e) => (e.key === 'Enter' || e.key === ' ') && onPress(),
        }
      : {};
  return (
    <div style={{ position: 'relative', height: 300 }}>
      <style>{press}</style>
      <div
        data-probe="pill"
        data-width={w.toFixed(2)}
        data-height={h.toFixed(2)}
        data-radius={r.toFixed(2)}
        style={{ position: 'absolute', top: 0, left: '50%', marginLeft: -Math.round(width / 2), width, height: h }}
      >
        <Shadows x={shoulder} w={w} h={h} r={clampedRadius(r, w, h)} openness={frame.openness} />
        <div style={{ position: 'absolute', inset: 0 }}>
          <IslaShape bodyWidth={w} bodyHeight={h} radius={r} shoulder={shoulder} openness={frame.openness} />
        </div>
        <div
          className="isla-pill-press"
          {...button}
          style={{
            position: 'absolute',
            left: shoulder,
            top: 0,
            width: w,
            height: h,
            overflow: 'hidden',
            cursor: button.onClick ? 'pointer' : 'default',
          }}
        >
          <Pager frame={frame} content={content} time={time} W={w} H={h} />
          {showCard ? (
            <div style={{ position: 'absolute', top: 0, left: Math.round((w - spec.states.open.body.width) / 2) }}>
              <NowPlayingCard progress={frame.cardReveal} content={content} onFold={onFold} />
            </div>
          ) : null}
        </div>
      </div>
    </div>
  );
}
