// The banner the island grows into: the picture, the summary with its time and close, the body (two lines, or the whole conversation once expanded), and the actions row that turns into the reply field.
import { useState } from 'react';
import { Button } from '../../kit/buttons/Button.jsx';
import { CircleButton } from '../../kit/buttons/CircleButton.jsx';
import { glyphs } from '../../kit/core/glyphs.js';
import { curves, useTween } from '../../kit/core/use-track.js';
import { agoText, canReply, noteApps, notes, threadOf } from '../data/notes.js';
import { bodyLines, canExpand, idsOf, notifSpec, replyStatusAt } from '../data/notif-model.js';
import { NoteFace } from './NoteFace.jsx';
import { ReplyField } from './ReplyField.jsx';

const b = notifSpec.banner;
const reply = 0xf045a;
const clip = { whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis' };

// The meta corner: the expand chevron when there is more, and "now" that
// gives way to the close button on hover or focus (NotificationView.qml:
// 188-216 swaps them the same way).
function Meta({ st, hot, on }) {
  const more = canExpand(st);
  const turn = useTween(st.expanded, 200, curves.outCubic);
  const swap = useTween(hot, 120, curves.outCubic);
  return (
    <span style={{ flex: 'none', display: 'flex', alignItems: 'center', gap: 2, height: b.line, marginTop: -2 }}>
      {more ? (
        <span style={{ transform: `rotate(${turn * 180}deg)` }}>
          <CircleButton
            glyph={glyphs.chevronDown}
            label={st.expanded ? 'Show less' : 'Show the whole conversation'}
            size={28}
            variant="quiet"
            onPress={on.expand}
          />
        </span>
      ) : null}
      <span style={{ position: 'relative', width: 30, height: 28, display: 'grid', placeItems: 'center' }}>
        <span style={{ fontSize: 12, color: 'var(--isla-inkFaint)', opacity: 1 - swap }}>now</span>
        <span
          style={{
            position: 'absolute',
            inset: 0,
            display: 'grid',
            placeItems: 'center',
            opacity: swap,
            pointerEvents: hot ? 'auto' : 'none',
          }}
        >
          <CircleButton glyph={glyphs.close} label="Dismiss" size={28} variant="quiet" onPress={on.dismiss} />
        </span>
      </span>
    </span>
  );
}

// Earlier messages of the same conversation, one line each, faint.
function Thread({ ids }) {
  return (
    <span style={{ display: 'grid', gap: b.threadGap, paddingBottom: 6 }}>
      {ids.map((id) => (
        <span
          key={id}
          style={{
            display: 'flex',
            gap: 8,
            height: b.threadLine,
            lineHeight: `${b.threadLine}px`,
            fontSize: 12.5,
            color: 'var(--isla-inkFaint)',
          }}
        >
          <span style={{ ...clip, flex: 1 }}>{notes[id].body}</span>
          <span style={{ flex: 'none' }}>{agoText(notes[id].ago)}</span>
        </span>
      ))}
    </span>
  );
}

function Actions({ st, on }) {
  const n = notes[st.note];
  const list = [
    ...(canReply(st.note) ? [{ label: 'Reply', glyph: reply, press: on.reply }] : []),
    ...n.actions.map((label) => ({ label, press: () => on.action?.(label) })),
  ].slice(0, 3);
  return (
    <div style={{ display: 'flex', gap: 6, marginTop: b.gap }}>
      {list.map((a) => (
        <Button
          key={a.label}
          size="sm"
          glyph={a.glyph}
          onPress={a.press}
          style={{ flex: 1, height: b.action, minWidth: 0 }}
        >
          {a.label}
        </Button>
      ))}
    </div>
  );
}

// `state`, `time`; `on` ({expand, dismiss, reply, action, draft, send,
// cancel, menu}); `forced` ({hot}) pins the hover look for stills.
export function Banner({ state: st, time, on = {}, forced = {} }) {
  const [hover, setHover] = useState(false);
  const hot = forced.hot ?? hover;
  const n = notes[st.note];
  const lines = bodyLines(st.note, st.expanded);
  const thread = st.expanded ? threadOf(st.note, idsOf(st)) : [];
  const status = replyStatusAt(st, time);
  return (
    <div
      role="dialog"
      aria-label={`${n.from}, ${noteApps[n.app].name}`}
      onPointerEnter={() => setHover(true)}
      onPointerLeave={() => setHover(false)}
      onFocus={() => setHover(true)}
      onContextMenu={on.menu}
      style={{ position: 'absolute', left: 0, top: 0, width: b.w, padding: b.pad, boxSizing: 'border-box' }}
    >
      <div style={{ display: 'flex', gap: b.textX }}>
        <NoteFace id={st.note} size={b.picture} />
        <div style={{ flex: 1, minWidth: 0, display: 'grid', gap: 2 }}>
          <div style={{ display: 'flex', alignItems: 'center', gap: 8, height: b.line }}>
            <span style={{ ...clip, flex: 1, fontSize: 14, fontWeight: 700, color: 'var(--isla-ink)' }}>{n.from}</span>
            <Meta st={st} hot={hot} on={on} />
          </div>
          {thread.length ? <Thread ids={thread} /> : null}
          <p
            style={{
              margin: 0,
              height: lines * b.line,
              fontSize: 13,
              lineHeight: `${b.line}px`,
              color: 'var(--isla-inkDim)',
              display: '-webkit-box',
              WebkitBoxOrient: 'vertical',
              WebkitLineClamp: lines,
              overflow: 'hidden',
            }}
          >
            {n.body}
          </p>
        </div>
      </div>
      <div style={{ marginLeft: b.picture + b.textX }}>
        {st.reply ? (
          <div style={{ marginTop: b.gap }}>
            <ReplyField
              value={st.reply.text}
              status={status}
              to={n.face ?? n.from}
              focus={Boolean(on.draft)}
              onChange={on.draft}
              onSend={on.send}
              onCancel={on.cancel}
            />
          </div>
        ) : (
          <Actions st={st} on={on} />
        )}
      </div>
    </div>
  );
}
