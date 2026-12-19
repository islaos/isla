// The pill's stories: each resting, playing, notifying and open state, a scripted tour through them, and one driven by clicks.
import { useHistory } from '../clock/history.js';
import { Pill } from './Pill.jsx';
import { pairsWith } from './motion/pill-motion.js';
import spec from './pill.spec.json';

// The history states behind each story state.
const states = {
  rest: { glance: 'home', media: false, card: false },
  media: { glance: 'home', media: true, card: false },
  notification: { glance: 'notification', media: false, card: false },
  open: { glance: 'home', media: true, card: true },
};

// Rest, music starts, a notification arrives and times out after its 5 s
// dwell (TempState.qml:35), the Now playing card opens, then closes.
const tour = [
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
  const button = { font: 'inherit', fontSize: 13, padding: '6px 12px', borderRadius: 14, border: 0, background: 'var(--isla-fill)', color: 'var(--isla-ink)', cursor: 'pointer' };
  return (
    <div style={{ display: 'flex', gap: 8, justifyContent: 'center' }}>
      <button type="button" style={button} onClick={() => send({ media: !state.media })}>
        {state.media ? 'Pause music' : 'Play music'}
      </button>
      <button type="button" style={button} onClick={() => send({ glance: state.glance === 'notification' ? 'home' : 'notification' })}>
        {state.glance === 'notification' ? 'Dismiss notification' : 'Send notification'}
      </button>
    </div>
  );
}

function PillStory({ script, interactive, ...args }) {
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

const g = spec.springs.growing;
const s = spec.springs.shrinking;
const range = (min, max, step) => ({ control: { type: 'range', min, max, step }, table: { category: 'Springs' } });
const text = { table: { category: 'Content' } };

export default {
  title: 'Isla/Pill',
  component: PillStory,
  parameters: { isla: { end: 1 } },
  args: {
    state: 'rest',
    shoulder: spec.shape.shoulder,
    radius: spec.states.rest.body.radius,
    widthGrowResponse: g.width.response,
    widthGrowDamping: g.width.dampingFraction,
    widthShrinkResponse: s.width.response,
    widthShrinkDamping: s.width.dampingFraction,
    heightGrowResponse: g.height.response,
    heightGrowDamping: g.height.dampingFraction,
    heightShrinkResponse: s.height.response,
    heightShrinkDamping: s.height.dampingFraction,
    radiusResponse: g.radius.response,
    radiusDamping: g.radius.dampingFraction,
    clock: '09:41',
    summary: 'Iris Moreau',
    app: 'Messages',
    body: 'Running ten minutes late, save me a seat',
    title: 'Slow Harbour',
    artist: 'The Quiet Fields',
    device: 'Desk speakers',
    upNext: 'Low Tide',
    elapsed: '1:42',
    length: '3:58',
    fraction: 0.42,
  },
  argTypes: {
    state: { control: { type: 'select' }, options: Object.keys(states) },
    shoulder: { control: { type: 'range', min: 0, max: 20, step: 1 }, table: { category: 'Shape' } },
    radius: { control: { type: 'range', min: 0, max: 16, step: 1 }, table: { category: 'Shape' } },
    ...Object.fromEntries(
      ['width', 'height'].flatMap((axis) => [
        [`${axis}GrowResponse`, range(0.1, 1.2, 0.01)],
        [`${axis}GrowDamping`, range(0.2, 1.2, 0.01)],
        [`${axis}ShrinkResponse`, range(0.1, 1.2, 0.01)],
        [`${axis}ShrinkDamping`, range(0.2, 1.2, 0.01)],
      ]),
    ),
    radiusResponse: range(0.1, 1.2, 0.01),
    radiusDamping: range(0.2, 1.2, 0.01),
    ...Object.fromEntries(['clock', 'summary', 'app', 'body', 'title', 'artist', 'device', 'upNext', 'elapsed', 'length'].map((k) => [k, text])),
    fraction: { control: { type: 'range', min: 0, max: 1, step: 0.01 }, table: { category: 'Content' } },
    script: { table: { disable: true } },
    interactive: { table: { disable: true } },
  },
};

export const Rest = { args: { state: 'rest' } };
export const Media = { args: { state: 'media' } };
export const Notification = { args: { state: 'notification' } };
export const Open = { args: { state: 'open' } };

export const Transitions = {
  args: { script: tour },
  argTypes: { state: { table: { disable: true } } },
  parameters: { isla: { end: 10.6 } },
};

export const Interactive = {
  args: { interactive: true },
  parameters: { isla: { end: 4 } },
};
