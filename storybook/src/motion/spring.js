// Isla's NativeSpring (packages/isla-motion/src/spring.cpp) in closed form, replayed from target changes so any instant of the timeline is exact.

// NativeSpring's defaults, SwiftUI's spring(response:dampingFraction:).
export const springDefaults = { response: 0.42, dampingFraction: 0.8, epsilon: 0.04 };

// The spring `dt` seconds after it left `value` at `velocity` toward
// `target`: {value, velocity, settled}. The same solution as step() in
// spring.cpp, including its settle test (within epsilon, slow enough).
export function springStep(state, target, dt, params = springDefaults) {
  const { response, dampingFraction: z, epsilon } = { ...springDefaults, ...params };
  const d0 = state.value - target;
  const v0 = state.velocity;
  const w0 = (2 * Math.PI) / Math.max(response, 0.01);
  let d;
  let v;
  if (z < 1) {
    const a = z * w0;
    const wd = w0 * Math.sqrt(1 - z * z);
    const b = (v0 + a * d0) / wd;
    const e = Math.exp(-a * dt);
    const c = Math.cos(wd * dt);
    const s = Math.sin(wd * dt);
    d = e * (d0 * c + b * s);
    v = e * ((b * wd - a * d0) * c - (a * b + d0 * wd) * s);
  } else {
    const k = v0 + w0 * d0;
    const e = Math.exp(-w0 * dt);
    d = (d0 + k * dt) * e;
    v = (k - w0 * (d0 + k * dt)) * e;
  }
  if (Math.abs(d) < epsilon && Math.abs(v) < epsilon * 20) return { value: target, velocity: 0, settled: true };
  return { value: target + d, velocity: v, settled: false };
}

// The spring's value at `time` given its target changes, each {at, target}
// in time order. The first one places it (a target set before the
// component completes snaps, as in Isla); each later one keeps the
// position and velocity the spring had at that instant.
export function springAt(changes, time, params) {
  if (!changes.length) return { value: 0, velocity: 0, settled: true };
  let state = { value: changes[0].target, velocity: 0, settled: true };
  let from = changes[0];
  for (const change of changes.slice(1)) {
    if (change.at > time) break;
    if (!state.settled) state = springStep(state, from.target, change.at - from.at, params);
    from = change;
    state = { ...state, settled: state.value === change.target && state.velocity === 0 };
  }
  return state.settled ? state : springStep(state, from.target, time - from.at, params);
}

// The settle test only runs on Isla's frames, so the spring can sit a hair
// off target in between; this samples the curve at `fps` for plots.
export function springCurve(from, to, params, seconds = 1.2, fps = 240) {
  const points = [];
  let state = { value: from, velocity: 0, settled: false };
  for (let i = 0; i <= seconds * fps; i++) {
    points.push({ t: i / fps, value: state.value });
    if (!state.settled) state = springStep(state, to, 1 / fps, params);
  }
  return points;
}
