// The Bluetooth page: the adapter's switch, my devices with battery and their inline actions, and the scan for others with Pair.
import { Button } from '../../../kit/buttons/Button.jsx';
import { Toggle } from '../../../kit/controls/Toggle.jsx';
import { Row } from '../../../kit/rows/Row.jsx';
import { Caption, Group, GroupNote } from '../../parts/Group.jsx';
import { BatteryMark, RowLead } from '../../parts/Marks.jsx';
import { EmptyGroup, LoadingLine } from '../../parts/StateLines.jsx';
import { g } from '../../parts/glyphs-extra.js';
import { found } from '../../data/fixtures.js';
import { foundAt, scanning } from '../../data/settings-state.js';

function DeviceRow({ d, open, act }) {
  return (
    <div
      style={{
        borderRadius: 16,
        background: open ? 'var(--isla-fill)' : 'transparent',
        transition: 'background-color 160ms ease-out',
      }}
    >
      <Row
        title={d.name}
        detail={
          <span style={{ color: d.connected ? 'var(--isla-accent)' : undefined }}>
            {d.connected ? 'Connected' : 'Paired'}
          </span>
        }
        leading={<RowLead glyph={d.glyph} tint={d.connected ? 'accent' : 'ink'} />}
        trailing={d.connected && d.battery != null ? <BatteryMark level={d.battery} /> : null}
        aria-expanded={open}
        onPress={() => act.device(d.id)}
      />
      {open ? (
        <div style={{ display: 'flex', justifyContent: 'flex-end', gap: 8, padding: '0 12px 12px 48px' }}>
          <Button variant="quiet" size="sm" glyph={g.deleteOutline} onPress={() => act.forgetDevice(d.id)}>
            Forget device
          </Button>
          <Button
            variant={d.connected ? 'secondary' : 'primary'}
            size="sm"
            onPress={() => act.connect(d.id, !d.connected)}
          >
            {d.connected ? 'Disconnect' : 'Connect'}
          </Button>
        </div>
      ) : null}
    </div>
  );
}

function Others({ bt, time, act, empty }) {
  const list = empty ? [] : foundAt(bt, found, time);
  const busy = scanning(bt, time);
  const pairing = (id) => bt.pairingId === id;
  return (
    <>
      <Caption
        trailing={
          busy ? null : (
            <Button variant="quiet" size="sm" glyph={g.reload} onPress={act.scan}>
              Scan
            </Button>
          )
        }
      >
        Other devices
      </Caption>
      {busy ? (
        <div style={{ height: 40, display: 'flex', alignItems: 'center', padding: '0 12px' }}>
          <LoadingLine label="Scanning" />
        </div>
      ) : null}
      {list.map((d) => (
        <Row
          key={d.id}
          title={d.name}
          detail={pairing(d.id) ? 'Pairing' : 'Not paired'}
          leading={<RowLead glyph={d.glyph} />}
          trailing={
            <Button variant="secondary" size="sm" onPress={() => act.pair(d.id)}>
              Pair
            </Button>
          }
        />
      ))}
      {!busy && !list.length ? (
        <GroupNote>
          {bt.scan == null
            ? 'Scan to find devices in pairing mode.'
            : 'Nothing found. Put the device in pairing mode, then Scan again.'}
        </GroupNote>
      ) : null}
    </>
  );
}

// AdapterGroup.qml and OthersGroup.qml. Off, the page says what the
// switch brings back, by name.
export function BluetoothPage({ st, time, act, look }) {
  const bt = st.bt;
  const head = <Toggle checked={bt.on} onChange={act.btOn} label="Bluetooth" />;
  if (!bt.on) {
    return (
      <Group label="Bluetooth" trailing={head} look={look(0)}>
        <GroupNote
          glyph={g.bluetoothOff}
        >{`Turn on Bluetooth to use ${bt.paired.map((d) => d.name).join(' and ') || 'your devices'}.`}</GroupNote>
      </Group>
    );
  }
  return (
    <div style={{ display: 'grid', gap: 12 }}>
      <Group label="Bluetooth" trailing={head} look={look(0)}>
        <GroupNote>Visible as &quot;Harbor Desk&quot; while this page is open.</GroupNote>
        <Caption first={false}>My devices</Caption>
        {bt.paired.length ? (
          bt.paired.map((d) => <DeviceRow key={d.id} d={d} open={bt.open === d.id} act={act} />)
        ) : (
          <EmptyGroup glyph={g.bluetooth} title="No devices yet" body="Devices you pair show here." />
        )}
      </Group>
      <Group look={look(1)}>
        <Others bt={bt} time={time} act={act} empty={st.load.bluetooth === 'empty'} />
      </Group>
    </div>
  );
}
