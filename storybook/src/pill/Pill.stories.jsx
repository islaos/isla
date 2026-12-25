// The pill's stories: each resting, playing, notifying and open state, a scripted tour through them, and one driven by clicks.
import spec from './pill.spec.json';
import { PillStory, states, tour } from './story/PillStory.jsx';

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
    ...Object.fromEntries(
      ['clock', 'summary', 'app', 'body', 'title', 'artist', 'device', 'upNext', 'elapsed', 'length'].map((k) => [
        k,
        text,
      ]),
    ),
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
