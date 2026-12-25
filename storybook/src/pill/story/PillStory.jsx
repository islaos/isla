// The component behind the Pill stories: the states and the tour they play, the spring and content args mapped to the pill's props, and the buttons of the interactive one.
import { useHistory } from '../../clock/history.js';
import { Pill } from '../Pill.jsx';
import { pairsWith } from '../motion/pill-motion.js';

// The history states behind each story state.
export const states = {
  rest: { glance: 'home', media: false, card: false },
  media: { glance: 'home', media: true, card: false },
  notification: { glance: 'notification', media: false, card: false },
  open: { glance: 'home', media: true, card: true },
};

// Rest, music starts, a notification arrives and times out after its 5 s
// dwell (TempState.qml:35), the Now playing card opens, then closes.
export const tour = [
  { at: 0, state: states.rest },
  { at: 0.5, state: { media: true } },
  { at: 1.5, state: { glance: 'notification' } },
  { at: 6.5, state: { glance: 'home' } },
  { at: 7.5, state: { card: true } },
  { at: 9.3, state: { card: false } },
];

function pairsOf(a) {
  const axis = (r, d) => ({ response: r, dampingFraction: d });
  return pairsWith({
    growing: {
      width: axis(a.widthGrowResponse, a.widthGrowDamping),
      height: axis(a.heightGrowResponse, a.heightGrowDamping),
      radius: axis(a.radiusResponse, a.radiusDamping),
    },
    shrinking: {
      width: axis(a.widthShrinkResponse, a.widthShrinkDamping),
      height: axis(a.heightShrinkResponse, a.heightShrinkDamping),
      radius: axis(a.radiusResponse, a.radiusDamping),
    },
  });
}

function contentOf(a) {
  const { clock, summary, app, body, title, artist, device, upNext, elapsed, length, fraction } = a;
  return { clock, summary, app, body, title, artist, device, upNext, elapsed, length, fraction };
}

function Controls({ state, send }) {
  const button = {
    font: 'inherit',
    fontSize: 13,
    padding: '6px 12px',
    borderRadius: 14,
    border: 0,
    background: 'var(--isla-fill)',
    color: 'var(--isla-ink)',
    cursor: 'pointer',
  };
  return (
    <div style={{ display: 'flex', gap: 8, justifyContent: 'center' }}>
      <button type="button" style={button} onClick={() => send({ media: !state.media })}>
        {state.media ? 'Pause music' : 'Play music'}
      </button>
      <button
        type="button"
        style={button}
        onClick={() => send({ glance: state.glance === 'notification' ? 'home' : 'notification' })}
      >
        {state.glance === 'notification' ? 'Dismiss notification' : 'Send notification'}
      </button>
    </div>
  );
}

export function PillStory({ script, interactive, ...args }) {
  const { history, time, state, send } = useHistory(script ?? [{ at: 0, state: states[args.state] ?? states.rest }]);
  const open = () => !state.card && send({ card: true });
  const fold = (event) => {
    event?.stopPropagation();
    send({ card: false });
  };
  return (
    <div style={{ display: 'grid', gap: 12, paddingBottom: 24 }}>
      <Pill
        history={history}
        time={time}
        content={contentOf(args)}
        pairs={pairsOf(args)}
        shoulder={args.shoulder}
        restRadius={args.radius}
        onPress={interactive ? open : undefined}
        onFold={interactive ? fold : undefined}
      />
      {interactive ? <Controls state={state} send={send} /> : null}
    </div>
  );
}
