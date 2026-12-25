// The editor under the table: size, file system and mount point of the chosen partition.
import { SegmentedControl, TextField } from '../../../kit';
import { fsOptions } from '../../data/manual.js';

function Field({ title, children }) {
  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: 6 }}>
      <span style={{ fontSize: 12, fontWeight: 700, color: 'var(--isla-inkDim)' }}>{title}</span>
      {children}
    </div>
  );
}

export function Editor({ part, free, onChange }) {
  const fixed = !part.fresh;
  return (
    <div
      style={{
        display: 'flex',
        gap: 20,
        alignItems: 'flex-end',
        padding: 16,
        borderRadius: 20,
        background: 'var(--isla-raised)',
      }}
    >
      <Field title="Size, GB">
        <TextField
          style={{ width: 96 }}
          label="Size in GB"
          value={String(part.size)}
          disabled={fixed}
          onChange={(v) => {
            const n = parseFloat(v);
            if (n > 0 && n <= part.size + free) onChange({ size: n });
          }}
        />
      </Field>
      <Field title="File system">
        <SegmentedControl
          label="File system"
          value={part.fs}
          disabled={fixed}
          onChange={(fs) => onChange({ fs })}
          options={
            fixed ? [{ value: part.fs, label: `${part.fs}, kept` }] : fsOptions.map((f) => ({ value: f, label: f }))
          }
        />
      </Field>
      <Field title="Mount point">
        <SegmentedControl
          label="Mount point"
          value={part.mount}
          onChange={(mount) => onChange({ mount, ...(mount === '/boot' && part.fresh ? { fs: 'fat32' } : {}) })}
          options={[
            { value: '', label: 'None' },
            { value: '/', label: '/' },
            { value: '/boot', label: '/boot' },
          ]}
        />
      </Field>
    </div>
  );
}
