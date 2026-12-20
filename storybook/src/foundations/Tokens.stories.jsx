// Every theme token of the built-in Dark and Light themes, resolved by the shell's own theme code.
import { themeTokens } from '../theme/tokens.js';

function Swatches({ variant }) {
  const tokens = themeTokens(variant);
  return (
    <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fill, minmax(150px, 1fr))', gap: 8 }}>
      {Object.entries(tokens).map(([name, css]) => (
        <div key={name} data-token={name} style={{ fontSize: 12 }}>
          <div style={{ height: 40, borderRadius: 8, background: css, border: '1px solid rgba(128,128,128,.35)' }} />
          <div style={{ marginTop: 4 }}>{name}</div>
          <div style={{ color: 'var(--isla-inkDim)', fontFamily: 'var(--isla-mono)' }}>{css}</div>
        </div>
      ))}
    </div>
  );
}

export default {
  title: 'Foundations/Tokens',
  parameters: { isla: { timeline: false } },
  render: (args) => (
    <div style={{ padding: 24 }}>
      <Swatches variant={args.variant} />
    </div>
  ),
  argTypes: { variant: { control: 'inline-radio', options: ['dark', 'light'] } },
};

export const Dark = { args: { variant: 'dark' } };
export const Light = { args: { variant: 'light' } };
