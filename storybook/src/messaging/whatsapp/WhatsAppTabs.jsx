// WhatsApp's other two tabs, which today's Isla hides with the nav rail: Status (the update rings and the viewer with its progress bars) and Calls (the log, missed in red, a press calls back), plus the tab bar that reaches them.
import { FocusRing, StateFills, bare } from '../../kit/core/Layers.jsx';
import { usePressable } from '../../kit/core/use-press.js';
import { Badge } from '../../kit/identity/Badge.jsx';
import { Glyph } from '../../pill/content/bits.jsx';
import { chatGlyphs as g } from '../parts/glyphs.js';
import { CallsList, StatusList } from './tabs/Lists.jsx';
import { tabSpec } from './tabs/spec.js';
import { StatusViewer } from './tabs/StatusViewer.jsx';

export { CallsList, StatusList, StatusViewer, tabSpec };

export const waTabs = [
  { id: 'chats', text: 'Chats', glyph: g.messageOutline },
  { id: 'status', text: 'Status', glyph: g.recordCircle },
  { id: 'calls', text: 'Calls', glyph: g.phone },
];

function Tab({ tab, on, badge, onPress }) {
  const { handlers, look } = usePressable({ disabled: !onPress }, 'capsule');
  return (
    <button
      type="button"
      role="tab"
      aria-selected={on}
      aria-label={`${tab.text}${badge ? `, ${badge} unread` : ''}`}
      onClick={onPress}
      {...handlers}
      style={{
        ...bare,
        position: 'relative',
        flex: 1,
        display: 'grid',
        justifyItems: 'center',
        gap: 2,
        padding: '6px 0',
        borderRadius: 14,
        transform: `scale(${look.scale})`,
        cursor: onPress ? 'pointer' : 'default',
      }}
    >
      <StateFills hover={look.hover} press={look.press} radius={14} />
      <FocusRing level={look.focus} radius={14} offset={-2} />
      <span
        style={{
          position: 'relative',
          display: 'flex',
          width: 48,
          height: 24,
          borderRadius: 12,
          alignItems: 'center',
          justifyContent: 'center',
          background: on ? 'var(--isla-accentTint)' : 'transparent',
        }}
      >
        <Glyph code={tab.glyph} size={18} color={on ? 'var(--isla-accent)' : 'var(--isla-inkDim)'} />
        {badge ? (
          <span style={{ position: 'absolute', top: -4, right: -2 }}>
            <Badge count={badge} size="sm" ring="var(--isla-raised)" />
          </span>
        ) : null}
      </span>
      <span style={{ fontSize: 11, fontWeight: on ? 700 : 500, color: on ? 'var(--isla-ink)' : 'var(--isla-inkDim)' }}>
        {tab.text}
      </span>
    </button>
  );
}

// `value` the open tab; `badges` {id: count}; `onPick(id)`.
export function TabBar({ value = 'chats', badges = {}, onPick }) {
  return (
    <div
      role="tablist"
      aria-label="WhatsApp"
      style={{
        display: 'flex',
        gap: 4,
        height: tabSpec.bar,
        padding: '0 8px 6px',
        boxSizing: 'border-box',
        borderTop: '1px solid var(--isla-line)',
        paddingTop: 4,
      }}
    >
      {waTabs.map((t) => (
        <Tab
          key={t.id}
          tab={t}
          on={value === t.id}
          badge={badges[t.id]}
          onPress={onPick ? () => onPick(t.id) : undefined}
        />
      ))}
    </div>
  );
}
