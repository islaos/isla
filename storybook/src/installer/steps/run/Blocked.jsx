// The page the installer cannot go past: no disk it can use. It says why, what to do, and has no Next.
import { EmptyState, Button, glyphs } from '../../../kit';

const cases = {
  disk: {
    title: 'No disk is big enough',
    body: 'islaOS needs 20 GB of free space and no disk here has it. Add a larger disk or free some space, then check again.',
    action: 'Check again',
  },
};

export function Blocked({ kind, onAction }) {
  const c = cases[kind];
  return (
    <div style={{ height: '100%', display: 'flex', alignItems: 'center', justifyContent: 'center' }}>
      <EmptyState
        glyph={glyphs.alert}
        tone="danger"
        title={c.title}
        body={c.body}
        action={<Button onPress={onAction}>{c.action}</Button>}
      />
    </div>
  );
}
