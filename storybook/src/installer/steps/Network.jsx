// Network: optional. The list of Wi-Fi networks, a password panel for a locked one, and the reminder that the install itself works offline.
import { Button, EmptyState, Toggle, glyphs } from '../../kit';
import { Glyph } from '../../pill/content/bits.jsx';
import { Banner } from '../parts/Cards.jsx';
import { PasswordField } from '../parts/PasswordField.jsx';
import { PickList } from '../parts/PickList.jsx';
import { networks } from '../data/fixtures.js';

export const wifiPassword = 'lantern-42';

function Ask({ st, set, net }) {
  const join = () =>
    st.wifiPass === wifiPassword
      ? set({ wifi: net.id, wifiAsk: null, wifiPass: '', wifiError: false })
      : set({ wifiError: true });
  return (
    <div style={{ display: 'flex', gap: 8, alignItems: 'center', padding: '12px 0 4px' }}>
      <PasswordField
        style={{ flex: 1 }}
        value={st.wifiPass}
        onChange={(v) => set({ wifiPass: v, wifiError: false })}
        label={`Password for ${net.id}`}
        error={st.wifiError}
        onSubmit={join}
        autoFocus
      />
      <Button variant="primary" disabled={!st.wifiPass} onPress={join}>
        Join
      </Button>
      <Button variant="quiet" onPress={() => set({ wifiAsk: null, wifiPass: '', wifiError: false })}>
        Cancel
      </Button>
    </div>
  );
}

export function Network({ st, set }) {
  const pick = (id) => {
    const net = networks.find((n) => n.id === id);
    if (net.secure && st.wifi !== id) set({ wifiAsk: id, wifiPass: '', wifiError: false });
    else set({ wifi: id, wifiAsk: null });
  };
  const items = networks.map((n) => ({
    id: n.id,
    title: n.id,
    detail: st.wifi === n.id ? 'Connected' : n.secure ? 'Secured' : 'Open',
    glyph: glyphs.wifi,
    trailing: n.secure ? <Glyph code={glyphs.lock} size={14} color="var(--isla-inkFaint)" /> : null,
  }));
  const ask = networks.find((n) => n.id === st.wifiAsk);
  return (
    <>
      <Banner title="You can skip this step.">
        islaOS installs without a connection. A network only lets the installer fetch updates, and you can join one
        later from the Wi-Fi menu.
      </Banner>
      <div style={{ display: 'flex', alignItems: 'center', gap: 12, margin: '16px 4px 8px' }}>
        <span style={{ flex: 1, fontSize: 13, fontWeight: 700, color: 'var(--isla-inkDim)' }}>Wi-Fi</span>
        <Toggle
          checked={st.wifiOn}
          label="Wi-Fi"
          onChange={(on) => set({ wifiOn: on, wifi: on ? st.wifi : null, wifiAsk: null })}
        />
      </div>
      {st.wifiOn ? (
        <>
          <PickList
            items={items}
            value={st.wifi ?? st.wifiAsk}
            onPick={pick}
            label="Wi-Fi networks"
            height={ask ? 214 : 280}
            density="setting"
          />
          {ask ? <Ask st={st} set={set} net={ask} /> : null}
          {st.wifiError ? (
            <p role="alert" style={{ margin: '4px 16px', fontSize: 12, color: 'var(--isla-danger)' }}>
              That password did not work. Try again.
            </p>
          ) : null}
        </>
      ) : (
        <EmptyState
          glyph={glyphs.wifiOff}
          title="Wi-Fi is off"
          body="Turn it on to see the networks around you, or continue offline."
          compact
        />
      )}
    </>
  );
}
