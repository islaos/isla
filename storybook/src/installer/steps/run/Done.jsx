// Done: the install is finished, take out the medium and restart.
import { Button, glyphs } from '../../../kit';
import { Glyph } from '../../../pill/content/bits.jsx';
import { restart } from '../../data/steps.js';

export function Done({ st, onRestart, onTry }) {
  return (
    <div
      style={{
        height: '100%',
        display: 'flex',
        flexDirection: 'column',
        alignItems: 'center',
        justifyContent: 'center',
        gap: 12,
        textAlign: 'center',
      }}
    >
      <span
        style={{
          width: 72,
          height: 72,
          borderRadius: 36,
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'center',
          background: 'var(--isla-accent)',
        }}
      >
        <Glyph code={glyphs.check} size={36} color="var(--isla-inkOnAccent)" />
      </span>
      <h2 style={{ margin: '8px 0 0', fontSize: 28, lineHeight: '34px' }}>
        islaOS is ready, {st.fullName.split(' ')[0] || 'friend'}.
      </h2>
      <p
        style={{
          margin: 0,
          maxWidth: 380,
          fontSize: 14,
          lineHeight: '20px',
          color: 'var(--isla-inkDim)',
          textWrap: 'pretty',
        }}
      >
        Remove the install medium, then restart. You will sign in as {st.user || 'you'} on {st.host}.
      </p>
      <div style={{ display: 'flex', gap: 12, marginTop: 16 }}>
        <Button variant="quiet" onPress={onTry}>
          Keep trying islaOS
        </Button>
        <Button variant="primary" glyph={restart} onPress={onRestart}>
          Restart now
        </Button>
      </div>
    </div>
  );
}
