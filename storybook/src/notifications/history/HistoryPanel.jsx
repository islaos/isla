// The notifications panel the island opens into: the head with Do not disturb, its note while it is on, Pending and Earlier as conversations, and Mark all as read with Clear all; or the caught up state.
import { Button } from '../../kit/buttons/Button.jsx';
import { CircleButton } from '../../kit/buttons/CircleButton.jsx';
import { glyphs } from '../../kit/core/glyphs.js';
import { EmptyState } from '../../kit/feedback/EmptyState.jsx';
import { Glyph, glyphs as pillGlyphs } from '../../pill/content/bits.jsx';
import { historyHeight, notifSpec, sectionsOf } from '../data/notif-model.js';
import { NoteGroup } from './NoteRow.jsx';

const h = notifSpec.history;
const checkAll = 0xf0139;

function summaryOf(st) {
  const pending = st.items.filter((i) => i.unread).length;
  if (!st.items.length) return 'Nothing new';
  return pending ? `${pending} pending, ${st.items.length} today` : `${st.items.length} today, all read`;
}

// ScreenHead.qml: the 40 disc in accentTint, the title 16 bold and the
// count 12 dim. Do not disturb sits here as a toggled button (proposed;
// today it lives in the panel's header and the Control center only).
function Head({ st, on }) {
  return (
    <div style={{ height: h.head, display: 'flex', alignItems: 'center', gap: 12, padding: '0 2px 0 4px' }}>
      <span
        style={{
          width: 40,
          height: 40,
          borderRadius: 20,
          background: st.dnd ? 'var(--isla-fill)' : 'var(--isla-accentTint)',
          display: 'grid',
          placeItems: 'center',
          flex: 'none',
        }}
      >
        <Glyph
          code={st.dnd ? glyphs.bellOff : pillGlyphs.bell}
          size={20}
          color={st.dnd ? 'var(--isla-inkDim)' : 'var(--isla-accent)'}
        />
      </span>
      <span style={{ flex: 1, minWidth: 0, display: 'grid', gap: 2 }}>
        <span id="notif-title" style={{ fontSize: 16, fontWeight: 700, color: 'var(--isla-ink)' }}>
          Notifications
        </span>
        <span style={{ fontSize: 12, color: 'var(--isla-inkDim)' }}>{summaryOf(st)}</span>
      </span>
      <CircleButton
        glyph={glyphs.bellOff}
        label="Do not disturb"
        aria-pressed={st.dnd}
        size={36}
        variant={st.dnd ? 'on' : 'quiet'}
        onPress={on.dnd}
      />
      <CircleButton glyph={glyphs.close} label="Close" size={36} variant="quiet" onPress={on.close} />
    </div>
  );
}

// While Do not disturb is on, a raised note says where new ones go.
function DndNote({ on }) {
  return (
    <div
      style={{
        height: h.dnd,
        marginBottom: 8,
        borderRadius: 18,
        background: 'var(--isla-raised)',
        display: 'flex',
        alignItems: 'center',
        gap: 10,
        padding: '0 6px 0 14px',
      }}
    >
      <span style={{ flex: 1, minWidth: 0, fontSize: 12.5, color: 'var(--isla-inkDim)' }}>
        <b style={{ color: 'var(--isla-ink)' }}>Do not disturb is on.</b> New ones wait here without a sound.
      </span>
      <Button size="sm" variant="quiet" onPress={on.dnd}>
        Turn off
      </Button>
    </div>
  );
}

function List({ st, on }) {
  return (
    <div style={{ display: 'grid', gap: h.rowGap }}>
      {sectionsOf(st).map((section) => (
        <section key={section.title} aria-label={section.title} style={{ display: 'grid', gap: h.rowGap }}>
          <h3
            style={{
              margin: 0,
              height: h.label,
              display: 'flex',
              alignItems: 'flex-end',
              paddingBottom: 6,
              boxSizing: 'border-box',
              paddingLeft: 12,
              fontSize: 12.5,
              fontWeight: 700,
              color: 'var(--isla-inkDim)',
            }}
          >
            {section.title}
          </h3>
          <div role="list" style={{ display: 'grid', gap: h.rowGap }}>
            {section.groups.map((g) => (
              <NoteGroup key={g.key} group={g} open={st.open.includes(g.key)} on={on} />
            ))}
          </div>
        </section>
      ))}
    </div>
  );
}

function Foot({ st, on }) {
  const unread = st.items.some((i) => i.unread);
  return (
    <div
      style={{
        height: h.foot,
        marginTop: h.footGap,
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'space-between',
        gap: 8,
      }}
    >
      <Button variant="quiet" glyph={checkAll} disabled={!unread} onPress={on.readAll}>
        Mark all as read
      </Button>
      <Button variant="secondary" glyph={glyphs.clearAll} onPress={on.clearAll}>
        Clear all
      </Button>
    </div>
  );
}

// `state`; `on` ({dnd, close, readAll, clearAll, note, toggle, dismiss,
// menu}). Laid out in fixed heights so the island's target matches it.
export function HistoryPanel({ state: st, on = {} }) {
  const height = historyHeight(st);
  return (
    <div
      role="dialog"
      aria-labelledby="notif-title"
      style={{
        position: 'absolute',
        left: 0,
        top: 0,
        width: h.w,
        height,
        padding: `${h.padT}px ${h.padX}px ${h.padB}px`,
        boxSizing: 'border-box',
        display: 'flex',
        flexDirection: 'column',
      }}
    >
      <div style={{ marginBottom: h.headGap }}>
        <Head st={st} on={on} />
      </div>
      {st.dnd ? <DndNote on={on} /> : null}
      {st.items.length ? (
        <>
          <div
            style={{
              flex: 1,
              minHeight: 0,
              overflow: 'auto',
              margin: '0 -4px',
              padding: '0 4px',
              maskImage: height >= h.max ? 'linear-gradient(#000 calc(100% - 24px), transparent)' : undefined,
            }}
          >
            <List st={st} on={on} />
          </div>
          <Foot st={st} on={on} />
        </>
      ) : (
        <div style={{ height: h.empty, display: 'grid', placeItems: 'center' }}>
          <EmptyState
            glyph={checkAll}
            title="You are all caught up"
            body={
              st.dnd
                ? 'Do not disturb is on, so new ones land here quietly.'
                : 'New notifications land here once their banner goes by.'
            }
          />
        </div>
      )}
    </div>
  );
}
