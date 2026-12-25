// The app the island opens into (WebAppView.qml as an activity, radius 28): here a Notes app with its header, actions and list, revealed once the island has room.
import { CircleButton } from '../../kit/buttons/CircleButton.jsx';
import { glyphs } from '../../kit/core/glyphs.js';
import { Row } from '../../kit/rows/Row.jsx';
import { changesOf } from '../../pill/motion/deck.js';
import { Section } from '../hub/parts/Section.jsx';

// The island while an app is open: 560 x 420 (proposed for a notes view),
// radius 28 and inset 10 as WebAppView.qml:41-70.
export const appSpec = {
  width: 560,
  height: 420,
  radius: 28,
  icon: { x: 20, y: 20, size: 40 },
  delays: { header: 120, list: 170 },
};

export const appSize = () => ({ activity: 'app', w: appSpec.width, h: appSpec.height, r: appSpec.radius });

// Where the open app's icon lands, from the body's top centre.
export const appIconSpot = { x: appSpec.icon.x - appSpec.width / 2, y: appSpec.icon.y, size: appSpec.icon.size };

// `history` and `time` from useHistory; `app` ({name}); `page` ({detail,
// items}); `width` the body's current width; `onBack()` returns to the
// hub (Esc does too); `onNew()` the header's add action.
export function AppView({ history, time, app, page, width, onBack, onNew }) {
  const open = changesOf(history, (s) => s.view === 'app');
  const w = appSpec.width;
  return (
    <div style={{ position: 'absolute', top: 0, left: (width - w) / 2, width: w, height: appSpec.height }}>
      <Section
        changes={open}
        time={time}
        delay={appSpec.delays.header}
        x={72}
        y={18}
        width={w - 72 - 16}
        height={44}
        origin="left"
        fromScale={0.97}
      >
        <div style={{ display: 'flex', alignItems: 'center', height: 44 }}>
          <div style={{ flex: 1, minWidth: 0 }}>
            <h2 style={{ margin: 0, fontSize: 17, fontWeight: 700, lineHeight: '22px' }}>{app?.name ?? 'App'}</h2>
            <div style={{ fontSize: 12, color: 'var(--isla-inkDim)' }}>{page.detail}</div>
          </div>
          <div style={{ display: 'flex', gap: 4 }}>
            <CircleButton glyph={glyphs.plus} label="New" size={34} variant="quiet" onPress={onNew} />
            <CircleButton glyph={glyphs.close} label="Back to the hub" size={34} variant="quiet" onPress={onBack} />
          </div>
        </div>
      </Section>
      <Section
        changes={open}
        time={time}
        delay={appSpec.delays.list}
        x={10}
        y={76}
        width={w - 20}
        height={appSpec.height - 86}
        origin="top"
        fromScale={0.98}
        label="Notes"
      >
        <div role="list" style={{ display: 'grid', gap: 4 }}>
          {page.items.map((note) => (
            <div role="listitem" key={note.id}>
              <Row
                title={note.title}
                detail={note.detail}
                glyph={note.glyph}
                trailing={<span style={{ fontSize: 11, color: 'var(--isla-inkFaint)' }}>Open</span>}
                onPress={() => {}}
              />
            </div>
          ))}
        </div>
      </Section>
    </div>
  );
}
