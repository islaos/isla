// Isla's spring: its curve for a response and damping fraction, and a dot moving on it in story time.
import { useHistory, useSpringOf } from '../clock/history.js';
import { springCurve, springDefaults } from '../motion/spring.js';

const W = 480;
const H = 160;

function Plot({ params }) {
  const points = springCurve(0, 1, params);
  const path = points.map((p, i) => `${i ? 'L' : 'M'}${(p.t / 1.2) * W},${H - 20 - p.value * (H - 50)}`).join(' ');
  return (
    <svg width={W} height={H} role="img" aria-label="Spring curve from 0 to 1">
      <line x1={0} x2={W} y1={30} y2={30} stroke="var(--isla-line)" strokeDasharray="4 4" />
      <path d={path} fill="none" stroke="var(--isla-accent)" strokeWidth={2} />
    </svg>
  );
}

function SpringDemo(params) {
  const { history, send, state } = useHistory([
    { at: 0, state: { side: 0 } },
    { at: 0.3, state: { side: 1 } },
    { at: 1.3, state: { side: 0 } },
  ]);
  const x = useSpringOf(history, (s) => s.side * (W - 24), params);
  return (
    <div style={{ padding: 24, display: 'grid', gap: 16 }}>
      <Plot params={params} />
      <div style={{ position: 'relative', width: W, height: 24, background: 'var(--isla-sheet)', borderRadius: 12 }}>
        <div
          data-probe="dot"
          style={{
            position: 'absolute',
            left: x,
            width: 24,
            height: 24,
            borderRadius: 12,
            background: 'var(--isla-accent)',
          }}
        />
      </div>
      <button type="button" onClick={() => send({ side: state.side ? 0 : 1 })} style={{ width: 'fit-content' }}>
        flip now
      </button>
    </div>
  );
}

export default {
  title: 'Foundations/Spring',
  component: SpringDemo,
  parameters: { isla: { end: 2.4 } },
  argTypes: {
    response: { control: { type: 'range', min: 0.1, max: 1.2, step: 0.01 } },
    dampingFraction: { control: { type: 'range', min: 0.2, max: 1.2, step: 0.01 } },
  },
};

export const Default = { args: { response: springDefaults.response, dampingFraction: springDefaults.dampingFraction } };
