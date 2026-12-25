// Account: who you are, the name the machine goes by, and the password, in the lock's own field.
import { TextField, glyphs } from '../../kit';
import { PasswordField, Strength } from '../parts/PasswordField.jsx';
import { deriveUser, hostError, strength, userError } from '../data/state.js';
import { g } from '../../settings/parts/glyphs-extra.js';

function Label({ children }) {
  return (
    <label
      style={{ display: 'block', margin: '0 0 6px 16px', fontSize: 12, fontWeight: 700, color: 'var(--isla-inkDim)' }}
    >
      {children}
    </label>
  );
}

export function Account({ st, set }) {
  const s = strength(st.pass);
  const mismatch = st.pass2 && st.pass !== st.pass2;
  return (
    <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '16px 20px' }}>
      <div style={{ gridColumn: '1 / 3' }}>
        <Label>Your name</Label>
        <TextField
          value={st.fullName}
          onChange={(v) => set({ fullName: v, ...(st.userEdited ? {} : { user: deriveUser(v) }) })}
          glyph={g.account}
          label="Your name"
          placeholder="Ada Lovelace"
          autoFocus
        />
      </div>
      <div>
        <Label>User name</Label>
        <TextField
          value={st.user}
          onChange={(v) => set({ user: v.toLowerCase(), userEdited: v !== '' })}
          label="User name"
          placeholder="ada"
          error={userError(st.user)}
        />
      </div>
      <div>
        <Label>Computer name</Label>
        <TextField
          value={st.host}
          onChange={(v) => set({ host: v.toLowerCase() })}
          glyph={glyphs.monitor}
          label="Computer name"
          error={hostError(st.host)}
        />
      </div>
      <div style={{ gridColumn: '1 / 3' }}>
        <Label>Password</Label>
        <PasswordField
          value={st.pass}
          onChange={(v) => set({ pass: v })}
          label="Password"
          placeholder="Choose a password"
        />
        <div style={{ marginTop: 8 }}>
          <Strength score={s.score} word={s.word} />
        </div>
      </div>
      <div style={{ gridColumn: '1 / 3' }}>
        <Label>Confirm password</Label>
        <PasswordField
          value={st.pass2}
          onChange={(v) => set({ pass2: v })}
          label="Confirm password"
          placeholder="Type it again"
          error={mismatch}
        />
        <p
          role="status"
          style={{
            margin: '8px 0 0 16px',
            height: 16,
            fontSize: 12,
            color: mismatch ? 'var(--isla-danger)' : 'var(--isla-inkDim)',
          }}
        >
          {mismatch
            ? 'The passwords do not match yet.'
            : st.pass2
              ? 'The passwords match.'
              : 'You sign in with this, and it unlocks the screen.'}
        </p>
      </div>
    </div>
  );
}
