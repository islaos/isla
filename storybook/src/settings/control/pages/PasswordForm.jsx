// The inline form a locked network opens to: the key field with its eye, the error when a key was refused, and Cancel beside Connect.
import { Button } from '../../../kit/buttons/Button.jsx';
import { CircleButton } from '../../../kit/buttons/CircleButton.jsx';
import { TextField } from '../../../kit/fields/TextField.jsx';
import { ErrorLine } from '../../parts/StateLines.jsx';
import { g } from '../../parts/glyphs-extra.js';

// PasswordForm.qml: the field 40 tall (radius 20) with the key glyph and
// an eye toggle; the buttons 12 below, right aligned; Enter connects, Esc
// cancels. Proposed: Connect waits for 8 characters, the shortest WPA
// key, so a stray Enter cannot spend an attempt; while connecting the
// field locks and Connect reads "Connecting".
export const minKey = 8;

function masked(text, reveal) {
  return reveal ? text : text.replace(/./g, '•');
}

export function PasswordForm({ network, net, act, autoFocus }) {
  const busy = net.outcome === 'connecting';
  const ready = net.pass.length >= minKey && !busy;
  const keys = (e) => {
    if (e.key === 'Enter' && ready) (e.preventDefault(), act.join(network.id));
    if (e.key === 'Escape') (e.preventDefault(), e.stopPropagation(), act.row(network.id));
  };
  const eye = (
    <CircleButton
      glyph={net.reveal ? g.eyeOff : g.eye}
      label={net.reveal ? 'Hide the password' : 'Show the password'}
      size={32}
      variant="quiet"
      onPress={act.reveal}
    />
  );
  return (
    <div style={{ display: 'grid', gap: 12, padding: '4px 12px 12px 48px' }}>
      <TextField
        value={masked(net.pass, net.reveal)}
        onChange={(text) => act.pass(net.reveal ? text : mergeMasked(net.pass, text))}
        placeholder={`Password for ${network.name}`}
        label={`Password for ${network.name}`}
        glyph={g.key}
        trailing={eye}
        disabled={busy}
        onKeyDown={keys}
        autoFocus={autoFocus}
      />
      {net.error === network.id ? (
        <ErrorLine
          text={`That password did not work for ${network.name}. Check it, then try again.`}
          style={{ padding: '0 4px' }}
        />
      ) : null}
      <div style={{ display: 'flex', justifyContent: 'flex-end', gap: 8 }}>
        <Button variant="quiet" onPress={() => act.row(network.id)}>
          Cancel
        </Button>
        <Button variant="primary" disabled={!ready} onPress={() => act.join(network.id)}>
          {busy ? 'Connecting' : 'Connect'}
        </Button>
      </div>
    </div>
  );
}

// The field shows dots; typing appends or deletes against the real text.
function mergeMasked(real, shown) {
  if (shown.length < real.length) return real.slice(0, shown.length);
  return real + shown.slice(real.length).replace(/•/g, '');
}
