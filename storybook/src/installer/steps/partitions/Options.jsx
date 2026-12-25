// What the first two modes share: the file system, the swap file and the encryption with its passphrase.
import { SegmentedControl, Toggle } from '../../../kit';
import { PasswordField } from '../../parts/PasswordField.jsx';

function Line({ title, detail, children }) {
  return (
    <div style={{ display: 'flex', alignItems: 'center', gap: 16, minHeight: 44 }}>
      <div style={{ flex: 1 }}>
        <div style={{ fontSize: 13, fontWeight: 700 }}>{title}</div>
        <div style={{ fontSize: 12, color: 'var(--isla-inkDim)' }}>{detail}</div>
      </div>
      {children}
    </div>
  );
}

export function Options({ st, set }) {
  return (
    <div style={{ marginTop: 16, padding: '8px 16px', borderRadius: 20, background: 'var(--isla-raised)' }}>
      <Line title="File system" detail="ext4 is the safe default. btrfs adds snapshots.">
        <SegmentedControl
          label="File system"
          value={st.fs}
          onChange={(fs) => set({ fs })}
          options={[
            { value: 'ext4', label: 'ext4' },
            { value: 'btrfs', label: 'btrfs' },
          ]}
        />
      </Line>
      <Line title="Swap" detail="A swap file lets the machine sleep to disk.">
        <SegmentedControl
          label="Swap size"
          value={st.swap}
          onChange={(swap) => set({ swap })}
          options={[
            { value: 0, label: 'None' },
            { value: 2, label: '2 GB' },
            { value: 4, label: '4 GB' },
            { value: 8, label: '8 GB' },
          ]}
        />
      </Line>
      <Line title="Encrypt the disk" detail="Ask for a passphrase every time the machine starts.">
        <Toggle label="Encrypt the disk" checked={st.crypt} onChange={(crypt) => set({ crypt })} />
      </Line>
      {st.crypt ? (
        <div style={{ padding: '4px 0 12px' }}>
          <PasswordField
            value={st.passphrase}
            onChange={(v) => set({ passphrase: v })}
            label="Disk passphrase"
            placeholder="Passphrase"
            autoFocus
          />
          <p style={{ margin: '8px 16px 0', fontSize: 12, color: 'var(--isla-inkDim)' }}>
            If you forget it, nobody can recover your files.
          </p>
        </div>
      ) : null}
    </div>
  );
}
