// A Bluetooth pairing request as the island shows it: the device, the question, the code to compare or the field to type into, Decline and Accept, and the time it waits.
import { Button } from '../../kit/buttons/Button.jsx';
import { TextField } from '../../kit/fields/TextField.jsx';
import { Glyph } from '../../pill/content/bits.jsx';
import { g } from '../parts/glyphs-extra.js';
import { groupedCode, pairingKinds, pairingSpec } from './pairing-copy.js';

function Head({ k, device }) {
  return (
    <div style={{ display: 'flex', alignItems: 'center', gap: 14 }}>
      <span
        aria-hidden="true"
        style={{
          width: 44,
          height: 44,
          borderRadius: 14,
          background: 'var(--isla-accentTint)',
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'center',
          flex: 'none',
        }}
      >
        <Glyph code={device.glyph ?? g.bluetooth} size={22} color="var(--isla-accent)" />
      </span>
      <div style={{ minWidth: 0 }}>
        <h2 id="pairing-title" style={{ margin: 0, fontSize: 15, fontWeight: 700, lineHeight: '20px' }}>
          {k.title(device.name)}
        </h2>
        <p style={{ margin: 0, fontSize: 13, lineHeight: '18px', color: 'var(--isla-inkDim)' }}>
          {k.body(device.name)}
        </p>
      </div>
    </div>
  );
}

// The 36 px bold code in two groups of three, 0.08em apart, on the fill.
function Code({ code }) {
  return (
    <div
      aria-label={`Code ${code.split('').join(' ')}`}
      style={{
        height: pairingSpec.code,
        borderRadius: 16,
        background: 'var(--isla-fill)',
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'center',
        fontSize: 30,
        fontWeight: 700,
        letterSpacing: '0.08em',
        fontVariantNumeric: 'tabular-nums',
        color: 'var(--isla-ink)',
      }}
    >
      {groupedCode(code)}
    </div>
  );
}

// Proposed: the foot's countdown drains as a 2 px line, so the 30 s
// limit reads at a glance rather than only in words.
function Foot({ k, left }) {
  const secs = Math.max(0, Math.ceil(left));
  return (
    <div style={{ display: 'grid', gap: 6 }}>
      <span
        style={{ fontSize: 12, color: 'var(--isla-inkFaint)', textAlign: 'center' }}
      >{`${k.display ? 'Cancels' : 'Declines'} by itself in ${secs} s.`}</span>
      <span
        aria-hidden="true"
        style={{ height: 2, borderRadius: 1, background: 'var(--isla-fill)', overflow: 'hidden' }}
      >
        <span
          style={{
            display: 'block',
            height: '100%',
            background: 'var(--isla-inkFaint)',
            transform: `scaleX(${left / pairingSpec.timeout})`,
            transformOrigin: 'left',
          }}
        />
      </span>
    </div>
  );
}

// `pairing` ({device, kind, code, at, entry}), `time`, `act` (accept,
// decline, pairEntry). The buttons stay disabled for the first 600 ms,
// so a key held from before cannot answer a request nobody read.
export function PairingCard({ pairing, time, act }) {
  const k = pairingKinds[pairing.kind] ?? pairingKinds.confirm;
  const armed = time - pairing.at >= pairingSpec.armTime;
  const left = Math.max(0, pairingSpec.timeout - (time - pairing.at));
  const entry = pairing.entry ?? '';
  const ready = armed && (k.show !== 'entry' || entry.length >= Math.min(k.digits, 6));
  const keys = (e) => {
    if (e.key === 'Enter' && ready) (e.preventDefault(), act.accept());
    if (e.key === 'Escape') (e.preventDefault(), e.stopPropagation(), act.decline());
  };
  return (
    <div
      role="alertdialog"
      aria-labelledby="pairing-title"
      onKeyDown={keys}
      style={{
        position: 'absolute',
        inset: 0,
        padding: `${pairingSpec.padTop}px ${pairingSpec.padX}px 20px`,
        display: 'grid',
        alignContent: 'start',
        gap: pairingSpec.gap,
        boxSizing: 'border-box',
      }}
    >
      <Head k={k} device={pairing.device} />
      {k.show === 'code' ? <Code code={pairing.code} /> : null}
      {k.show === 'entry' ? (
        <TextField
          value={entry}
          onChange={(v) => act.pairEntry?.(v.replace(/\D/g, '').slice(0, k.digits))}
          placeholder={k.digits === 6 ? '6 digits' : 'PIN'}
          label="Pairing code"
          glyph={g.key}
          autoFocus={act.live}
        />
      ) : null}
      <div style={{ display: 'flex', gap: 8 }}>
        {k.display ? (
          <Button variant="secondary" style={{ flex: 1 }} onPress={act.decline}>
            Cancel
          </Button>
        ) : (
          <>
            <Button variant="quiet" style={{ flex: 1 }} disabled={!armed} onPress={act.decline}>
              Decline
            </Button>
            <Button
              variant="primary"
              style={{ flex: 1 }}
              disabled={!ready}
              onPress={act.accept}
              autoFocus={act.live && armed}
            >
              {k.show === 'code' ? 'Pair' : 'Accept'}
            </Button>
          </>
        )}
      </div>
      <Foot k={k} left={left} />
    </div>
  );
}
