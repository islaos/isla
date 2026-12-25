// The one question a repeating event needs before a delete or an edit: this event, this and following, or all of them, as three radio rows and a destructive Delete.
import { Button } from '../../kit/buttons/Button.jsx';
import { Press } from '../parts/Press.jsx';

// Proposed (the shell deletes a repeating event's one instance with no
// question): 380 wide, radius 24, padding 16; radio rows 40 high radius
// 12, the dot 18 with a 2 px ring, accent when picked.
export const scopeSpec = { width: 380, radius: 24, pad: 16, row: 40, rowRadius: 12, dot: 18 };

const scopes = [
  { value: 'one', label: 'This event' },
  { value: 'following', label: 'This and following events' },
  { value: 'all', label: 'All events' },
];

function Dot({ on }) {
  const s = scopeSpec.dot;
  return (
    <span
      aria-hidden="true"
      style={{
        width: s,
        height: s,
        borderRadius: s / 2,
        boxSizing: 'border-box',
        border: `2px solid ${on ? 'var(--isla-accent)' : 'var(--isla-border)'}`,
        display: 'grid',
        placeItems: 'center',
        flex: 'none',
      }}
    >
      {on ? <span style={{ width: 8, height: 8, borderRadius: 4, background: 'var(--isla-accent)' }} /> : null}
    </span>
  );
}

// `event`, `pick` ('one', 'following', 'all'), `act` ({scopePick,
// removeScoped, cancel}).
export function ScopeSheet({ event: e, pick, act = {} }) {
  const s = scopeSpec;
  return (
    <div
      role="dialog"
      aria-label="Delete a repeating event"
      style={{
        width: s.width,
        boxSizing: 'border-box',
        padding: s.pad,
        borderRadius: s.radius,
        background: 'var(--isla-overlay)',
        border: '1px solid var(--isla-line)',
        boxShadow: '0 12px 32px var(--isla-shadow)',
        display: 'grid',
        gap: 12,
      }}
    >
      <div style={{ display: 'grid', gap: 4, padding: '0 4px' }}>
        <h2 style={{ margin: 0, fontSize: 15, fontWeight: 700 }}>Delete {e.title}?</h2>
        <span style={{ fontSize: 13, color: 'var(--isla-inkDim)' }}>
          It repeats {e.repeat?.toLowerCase() ?? 'often'}.
        </span>
      </div>
      <div role="radiogroup" aria-label="Which events" style={{ display: 'grid', gap: 2 }}>
        {scopes.map((o) => (
          <Press
            key={o.value}
            role="radio"
            aria-checked={pick === o.value}
            radius={s.rowRadius}
            selected={pick === o.value}
            onPress={() => act.scopePick?.(o.value)}
            style={{ height: s.row }}
          >
            <span
              style={{ display: 'flex', alignItems: 'center', gap: 12, height: s.row, padding: '0 12px', fontSize: 13 }}
            >
              <Dot on={pick === o.value} />
              {o.label}
            </span>
          </Press>
        ))}
      </div>
      <div style={{ display: 'flex', justifyContent: 'flex-end', gap: 8 }}>
        <Button size="sm" variant="quiet" onPress={act.cancel}>
          Cancel
        </Button>
        <Button size="sm" variant="destructive" onPress={() => act.removeScoped?.(e, pick)}>
          Delete
        </Button>
      </div>
    </div>
  );
}
