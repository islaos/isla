// Port of shell/pill/PillMotion.qml: the body's width, height and radius springs, each on its own pair, stepped frame by frame in story time.
import { springStep } from '../../motion/spring.js';
import spec from '../pill.spec.json';

const AXES = ['width', 'height', 'radius'];
const KEY = { width: 'w', height: 'h', radius: 'r' };

// The pairs from the spec, each axis overridable ({growing: {width:
// {response, dampingFraction}}, ...}) from the story's controls.
export function pairsWith(overrides = {}) {
  const pick = (kind) =>
    Object.fromEntries(AXES.map((axis) => [axis, { ...spec.springs[kind][axis], ...overrides[kind]?.[axis] }]));
  return { growing: pick('growing'), shrinking: pick('shrinking') };
}

function spring(value) {
  return { value, velocity: 0, settled: true };
}

// Steps the three springs from 0 to `time` at the spec's frame rate (the
// island's own frames step them, Waves.windowSpring). `targetAt(t)` gives
// {activity, w, h, r}: the activity on screen and its implicit size.
//
// When the activity changes (PillMotion.qml:37-40) the pair is chosen,
// growing unless it is the pager, and the springs morph toward it. Once a
// morph into the `direct` pager settles, the springs follow its size frame
// by frame (L11-12, L27, `follow`).
export function pillAt(time, targetAt, pairs) {
  const dt = 1 / spec.springs.frameRate;
  const first = targetAt(0);
  const springs = { width: spring(first.w), height: spring(first.h), radius: spring(first.r) };
  let activity = first.activity;
  let pair = pairs.shrinking;
  let morphing = false;
  for (let t = 0; t < time; ) {
    const step = Math.min(dt, time - t);
    t += step;
    const target = targetAt(t);
    if (target.activity !== activity) {
      activity = target.activity;
      pair = activity === 'pager' ? pairs.shrinking : pairs.growing;
      morphing = true;
      for (const axis of AXES) springs[axis].settled = false;
    }
    const direct = activity === 'pager' && !morphing;
    for (const axis of AXES) {
      const goal = target[KEY[axis]];
      if (direct) springs[axis] = spring(goal);
      else if (!springs[axis].settled || springs[axis].value !== goal)
        springs[axis] = springStep(springs[axis], goal, step, pair[axis]);
    }
    if (morphing && AXES.every((axis) => springs[axis].settled)) morphing = false;
  }
  return { w: springs.width.value, h: springs.height.value, r: springs.radius.value, morphing };
}
