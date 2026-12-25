// The Network page: the wired link, Wi-Fi with its switch, the connected network, known and other networks opening in place, and the links out.
import { Toggle } from '../../../kit/controls/Toggle.jsx';
import { Row } from '../../../kit/rows/Row.jsx';
import { Glyph } from '../../../pill/content/bits.jsx';
import { Caption, Group, GroupNote, SettingLine } from '../../parts/Group.jsx';
import { EmptyGroup, ErrorLine, LoadingRows } from '../../parts/StateLines.jsx';
import { g } from '../../parts/glyphs-extra.js';
import { networks } from '../../data/fixtures.js';
import { netAt } from '../../data/settings-state.js';
import { NetworkRow } from './NetworkRow.jsx';

function WifiList({ net, act, load }) {
  if (load === 'loading') return <LoadingRows label="Looking for networks" rows={3} />;
  if (load === 'error')
    return (
      <ErrorLine
        text="NetworkManager did not answer, so the list is empty."
        action={{ label: 'Retry', glyph: g.reload, onPress: () => act.retry('network') }}
      />
    );
  if (load === 'empty')
    return (
      <EmptyGroup
        glyph={g.wifiOff}
        title="No networks in range"
        body={
          net.wired
            ? 'Wi-Fi keeps looking. The wired connection keeps you online.'
            : 'Wi-Fi keeps looking. Move closer to the router, or plug in a cable.'
        }
        action={{ label: 'Scan again', glyph: g.reload, onPress: () => act.retry('network') }}
      />
    );
  const connected = networks.filter((n) => n.id === net.connected);
  const known = networks.filter((n) => n.id !== net.connected && net.saved.includes(n.id));
  const others = networks.filter((n) => n.id !== net.connected && !net.saved.includes(n.id));
  const rows = (list) => list.map((n) => <NetworkRow key={n.id} n={n} net={net} act={act} />);
  return (
    <>
      {rows(connected)}
      {known.length ? <Caption first={!connected.length}>Known networks</Caption> : null}
      {rows(known)}
      <Caption first={false}>Other networks</Caption>
      {rows(others)}
    </>
  );
}

// NetworkPage.qml's three groups. `embedded` drops "More settings" (the
// app is the settings). `look(i)` is the page's stagger.
export function NetworkPage({ st, time, act, look, embedded }) {
  const net = netAt(st.net, time);
  const load = st.load.network;
  return (
    <div style={{ display: 'grid', gap: 12 }}>
      <Group look={look(0)}>
        <SettingLine
          glyph={g.lan}
          tint={net.wired ? 'accent' : 'inkDim'}
          title="Wired"
          detail={net.wired ? 'Connected, 1 Gb/s, enp6s0' : 'Cable unplugged'}
          detailTint={net.wired ? 'accent' : undefined}
        />
      </Group>
      <Group label="Wi-Fi" trailing={<Toggle checked={net.wifi} onChange={act.wifi} label="Wi-Fi" />} look={look(1)}>
        {net.wifi ? (
          <WifiList net={net} act={act} load={load} />
        ) : (
          <GroupNote glyph={g.wifiOff}>
            {net.wired
              ? 'Wi-Fi is off. The wired connection keeps you online.'
              : 'Wi-Fi is off, and no cable is plugged in: you are offline.'}
          </GroupNote>
        )}
      </Group>
      <Group look={look(2)}>
        <Row
          title="VPN"
          detail={st.tiles.vpn ? 'Office tunnel, connected' : 'Office tunnel, off'}
          glyph={g.vpn}
          trailing={<Toggle checked={st.tiles.vpn} onChange={() => act.tile('vpn')} label="VPN" />}
        />
        {embedded ? null : (
          <Row
            title="More settings"
            detail="Hidden networks, static IP, proxies"
            glyph={g.appCog}
            trailing={<Glyph code={g.openInNew} size={16} color="var(--isla-inkFaint)" />}
            onPress={() => act.openSettings('network')}
          />
        )}
      </Group>
    </div>
  );
}
