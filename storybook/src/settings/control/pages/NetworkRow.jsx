// One Wi-Fi network: its signal glyph, name and line, which opens in place to the password form (locked and unsaved), the details (connected) or a Connect button.
import { Button } from '../../../kit/buttons/Button.jsx';
import { Row } from '../../../kit/rows/Row.jsx';
import { Glyph } from '../../../pill/content/bits.jsx';
import { RowLead } from '../../parts/Marks.jsx';
import { g, wifiGlyph } from '../../parts/glyphs-extra.js';
import { DetailsGrid } from './DetailsGrid.jsx';
import { PasswordForm } from './PasswordForm.jsx';

function lineOf(n, net) {
  if (net.outcome === 'connecting' && net.attempt?.id === n.id) return ['Connecting', 'accent'];
  if (net.connected === n.id) return ['Connected', 'accent'];
  if (net.error === n.id) return ['Wrong password', 'danger'];
  if (net.saved.includes(n.id)) return [`Saved, ${n.security}`];
  return [n.security === 'Open' ? 'Open network' : n.security];
}

function Body({ n, net, act }) {
  if (net.connected === n.id) return <DetailsGrid id={n.id} act={act} />;
  if (n.security !== 'Open' && !net.saved.includes(n.id))
    return <PasswordForm network={n} net={net} act={act} autoFocus={act.live} />;
  const busy = net.outcome === 'connecting';
  return (
    <div style={{ display: 'flex', justifyContent: 'flex-end', gap: 8, padding: '0 12px 12px 48px' }}>
      {net.saved.includes(n.id) ? (
        <Button variant="quiet" size="sm" onPress={() => act.forget(n.id)}>
          Forget
        </Button>
      ) : null}
      <Button variant="primary" size="sm" disabled={busy} onPress={() => act.join(n.id)}>
        {busy ? 'Connecting' : 'Connect'}
      </Button>
    </div>
  );
}

// NetworkRow.qml: 52 tall; an open row takes the `fill` behind it and its
// inline part (proposed: the fill spans row and part as one card, r16).
export function NetworkRow({ n, net, act }) {
  const open = net.open === n.id;
  const [line, tint] = lineOf(n, net);
  const locked = n.security !== 'Open';
  const lead = <RowLead glyph={wifiGlyph(n.signal, locked)} tint={tint === 'accent' ? 'accent' : 'ink'} />;
  return (
    <div
      style={{
        borderRadius: 16,
        background: open ? 'var(--isla-fill)' : 'transparent',
        transition: 'background-color 160ms ease-out',
      }}
    >
      <Row
        title={n.name}
        detail={<span style={{ color: tint ? `var(--isla-${tint})` : undefined }}>{line}</span>}
        leading={lead}
        trailing={<Glyph code={open ? g.chevronUp : g.chevronDown} size={16} color="var(--isla-inkFaint)" />}
        aria-expanded={open}
        onPress={() => act.row(n.id)}
        style={{ position: 'relative' }}
      />
      {open ? <Body n={n} net={net} act={act} /> : null}
    </div>
  );
}
