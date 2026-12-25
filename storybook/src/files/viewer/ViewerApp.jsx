// The Viewer the island grows into: the picture flies from its thumbnail into the well while the island takes its shape, then the head, the transport, the folder strip and the info panel reveal around it.
import { motion } from '../../kit/core/use-track.js';
import { useSpringOf } from '../../clock/history.js';
import { changesOf } from '../../pill/motion/deck.js';
import { Glyph } from '../../pill/content/bits.jsx';
import { Section } from '../../shell/hub/parts/Section.jsx';
import { itemOf, mediaOf } from '../data/files-state.js';
import { nameOfPath, folders } from '../data/tree.js';
import { Photo } from '../parts/Photo.jsx';
import { FolderStrip } from './FolderStrip.jsx';
import { InfoPanel } from './InfoPanel.jsx';
import { Transport } from './Transport.jsx';
import { positionOf } from './viewer-act.js';
import { boxAt, viewerSpec } from './viewer-geometry.js';
import { ViewerHead } from './ViewerHead.jsx';

// Proposed (today the Viewer opens as its own window): the picture
// travels from its thumbnail to the well on the slide spring (0.36 /
// 0.8) while the island resizes on PillMotion's, so the eye never loses
// it; the chrome reveals 120 / 180 / 240 ms after, and the info panel
// slides in on the same spring the island widens on.
export const viewerMotion = { head: 120, transport: 180, strip: 240, panelRise: 16 };

const mix = (a, b, p) => a + (b - a) * p;

function Well({ item, rect, radius, position, playing, opacity }) {
  return (
    <div
      style={{
        position: 'absolute',
        left: rect.x,
        top: rect.y,
        width: rect.w,
        height: rect.h,
        opacity,
        borderRadius: radius,
        overflow: 'hidden',
        boxShadow: '0 12px 32px var(--isla-shadow)',
      }}
    >
      <Photo photo={item.photo} width="100%" height="100%" t={position} />
      {item.kind === 'video' && !playing ? (
        <span
          aria-hidden="true"
          style={{
            position: 'absolute',
            left: '50%',
            top: '50%',
            display: 'grid',
            placeItems: 'center',
            width: 56,
            height: 56,
            marginLeft: -28,
            marginTop: -28,
            borderRadius: '50%',
            background: 'var(--isla-overlay)',
          }}
        >
          <Glyph code={0xf040a} size={28} color="var(--isla-ink)" />
        </span>
      ) : null}
    </div>
  );
}

// The well's rect in the body: from the thumbnail (`from`, relative to
// the body's top centre) to the well at `p`.
function flight(from, well, left, bodyW, p) {
  if (!from) return { x: left + well.x, y: well.y, w: well.w, h: well.h };
  const fx = bodyW / 2 + from.dx;
  return {
    x: mix(fx, left + well.x, p),
    y: mix(from.y, well.y, p),
    w: mix(from.w, well.w, p),
    h: mix(from.h, well.h, p),
  };
}

// `history`, `time`, `state`, `body` ({w, h}), `act`.
export function ViewerApp({ history, time, state: st, body, act = {} }) {
  const s = viewerSpec;
  const zoom = useSpringOf(history, (x) => (x.view === 'viewer' ? 1 : 0), motion.slide);
  const info = useSpringOf(history, (x) => (x.info ? 1 : 0), motion.slide);
  const item = itemOf(st, st.open);
  if (!item?.photo) return null;
  const list = mediaOf(st, st.open);
  const index = Math.max(
    0,
    list.findIndex((i) => i.id === st.open),
  );
  const where = nameOfPath(Object.keys(folders).find((k) => folders[k].some((i) => i.id === st.open)) ?? st.path);
  const box = boxAt(item, info);
  const left = (body.w - box.w) / 2;
  const open = changesOf(history, (x) => x.view === 'viewer');
  const rect = flight(st.from, box.well, left, body.w, zoom);
  const position = positionOf(st, item, time);
  const at = (delay, y, height, label, children, x = s.pad, width = box.w - s.pad * 2) => (
    <Section
      changes={open}
      time={time}
      delay={delay}
      x={left + x}
      y={y}
      width={width}
      height={height}
      origin="top"
      fromScale={0.98}
      label={label}
    >
      {children}
    </Section>
  );
  return (
    <>
      {at(
        viewerMotion.head,
        s.headY,
        s.head,
        undefined,
        <ViewerHead item={item} index={index} count={list.length} where={where} info={st.info} act={act} />,
      )}
      <Well
        item={item}
        rect={rect}
        radius={mix(10, s.wellRadius, zoom)}
        position={position}
        playing={Boolean(st.playing)}
        opacity={st.from ? Math.min(1, zoom * 4) : zoom}
      />
      {item.kind === 'video'
        ? at(
            viewerMotion.transport,
            box.transportY,
            s.transport,
            'Playback',
            <Transport item={item} position={position} playing={Boolean(st.playing)} muted={st.muted} act={act} />,
            s.pad,
            box.stage,
          )
        : null}
      {at(
        viewerMotion.strip,
        box.stripY,
        s.strip,
        undefined,
        <FolderStrip list={list} current={st.open} width={box.w - s.pad * 2} act={act} />,
      )}
      {info > 0.01 ? (
        <div
          aria-hidden={info < 0.5 ? true : undefined}
          inert={info < 0.5 ? true : undefined}
          style={{
            position: 'absolute',
            left: left + box.panelX,
            top: s.wellY,
            width: s.panel,
            height: box.stripY - s.gap - s.wellY,
            opacity: Math.min(1, info),
            transform: `translateX(${(1 - info) * viewerMotion.panelRise}px)`,
          }}
        >
          <InfoPanel item={item} where={where} act={act} />
        </div>
      ) : null}
    </>
  );
}
