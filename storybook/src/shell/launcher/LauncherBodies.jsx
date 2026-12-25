// What the launcher shows under its field, one body per mode: app and settings results with a sliding highlight, the calculator's answer, the emoji grid and the clipboard history.
import { bare } from '../../kit/core/Layers.jsx';
import { Note } from '../../kit/feedback/EmptyState.jsx';
import { AppIcon } from '../../kit/identity/AppIcon.jsx';
import { Row } from '../../kit/rows/Row.jsx';
import { actionOf, launcherSpec } from './launcher-model.js';

const s = launcherSpec;

// A key and what it does, as LauncherFooter.qml's hints (proposed: one
// line under every body that has a selection).
export function KeyHint({ keys }) {
  return (
    <div
      aria-hidden="true"
      style={{
        display: 'flex',
        gap: 14,
        justifyContent: 'flex-end',
        padding: '0 12px',
        fontSize: 11,
        lineHeight: '24px',
        color: 'var(--isla-inkFaint)',
      }}
    >
      {keys.map(([key, what]) => (
        <span key={key}>
          <span style={{ color: 'var(--isla-inkDim)', fontWeight: 700 }}>{key}</span> {what}
        </span>
      ))}
    </div>
  );
}

function Empty({ text }) {
  return (
    <div style={{ height: s.note, display: 'flex', alignItems: 'center', justifyContent: 'center' }}>
      <Note>{text}</Note>
    </div>
  );
}

// `items` the results, `sel` the selected index, `glide` the highlight's
// spring (in rows), `onRun(item, i)`, `onMenu(event, item)`. The fill
// slides between rows (LauncherView.qml:180, response 0.3) instead of
// jumping, and the selected row names what Enter does.
export function AppsBody({ items, sel, glide, idBase, onRun, onMenu, query }) {
  if (!items.length) return <Empty text={`Nothing matches "${query}". Try = to calculate.`} />;
  return (
    <div role="listbox" id={`${idBase}-list`} aria-label="Results" style={{ position: 'relative' }}>
      <div
        aria-hidden="true"
        style={{
          position: 'absolute',
          left: 0,
          right: 0,
          top: 0,
          height: s.rows.height,
          borderRadius: 14,
          background: 'var(--isla-selected)',
          transform: `translateY(${glide * s.rows.pitch}px)`,
        }}
      />
      {items.map((item, i) => (
        <Row
          key={item.id}
          id={`${idBase}-${i}`}
          role="option"
          aria-selected={i === sel}
          tabIndex={-1}
          title={item.name}
          detail={item.detail}
          leading={<AppIcon app={item} size={28} variant="tile" />}
          marked={Boolean(item.running)}
          trailing={
            i === sel ? (
              <span style={{ fontSize: 11, color: 'var(--isla-inkDim)', whiteSpace: 'nowrap' }}>{actionOf(item)}</span>
            ) : null
          }
          onPress={() => onRun?.(item, i)}
          onContextMenu={(e) => onMenu?.(e, item)}
          style={{ marginBottom: i < items.length - 1 ? s.rows.pitch - s.rows.height : 0 }}
        />
      ))}
    </div>
  );
}

// The calculator (CalcBody): the answer large, the sum under it; a
// sentence instead of "NaN" while the sum is unfinished.
export function CalcBody({ value, expr }) {
  if (value == null)
    return <Empty text={expr ? 'Keep typing: the sum is not finished yet.' : 'Type a sum, like = 12 * (3 + 4).'} />;
  return (
    <div role="status" aria-live="polite">
      <div
        style={{
          height: s.calc.height,
          padding: '0 16px',
          display: 'flex',
          flexDirection: 'column',
          justifyContent: 'center',
          borderRadius: 16,
          background: 'var(--isla-fill)',
        }}
      >
        <span style={{ fontSize: 26, fontWeight: 700, lineHeight: '32px', fontVariantNumeric: 'tabular-nums' }}>
          {value}
        </span>
        <span style={{ fontSize: 12, color: 'var(--isla-inkDim)' }}>{expr} =</span>
      </div>
      <KeyHint
        keys={[
          ['Enter', 'copy the answer'],
          ['Esc', 'close'],
        ]}
      />
    </div>
  );
}

function EmojiCell({ item, i, sel, idBase, onRun }) {
  const lit = i === sel;
  return (
    <button
      type="button"
      id={`${idBase}-${i}`}
      role="option"
      aria-selected={lit}
      aria-label={item.name}
      tabIndex={-1}
      onClick={() => onRun?.(item, i)}
      style={{
        ...bare,
        width: s.emoji.cell,
        height: s.emoji.cell,
        borderRadius: 16,
        fontSize: 30,
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'center',
        background: lit ? 'var(--isla-selected)' : 'transparent',
        cursor: 'pointer',
      }}
    >
      {item.char}
    </button>
  );
}

// The emoji grid (EmojiBody): 8 across at 68, the selected one filled
// and named in the footer.
export function EmojiBody({ items, sel, idBase, onRun, query }) {
  if (!items.length) return <Empty text={`No emoji called "${query}".`} />;
  const pick = items[Math.min(sel, items.length - 1)];
  return (
    <div>
      <div
        role="listbox"
        aria-label="Emoji"
        style={{
          display: 'grid',
          gridTemplateColumns: `repeat(${s.emoji.cols}, ${s.emoji.pitch}px)`,
          gridAutoRows: s.emoji.pitch,
          justifyContent: 'center',
          alignItems: 'center',
          justifyItems: 'center',
          maxHeight: s.emoji.rows * s.emoji.pitch,
          overflow: 'hidden',
        }}
      >
        {items.map((item, i) => (
          <EmojiCell key={item.name} item={item} i={i} sel={sel} idBase={idBase} onRun={onRun} />
        ))}
      </div>
      <KeyHint
        keys={[
          [pick.name, ''],
          ['Enter', 'copy'],
          ['Arrows', 'move'],
        ]}
      />
    </div>
  );
}

// The clipboard history (ClipBody): newest first, Enter pastes, Delete
// forgets the selected entry.
export function ClipBody({ items, sel, idBase, onRun, onMenu }) {
  if (!items.length) return <EmptyClip />;
  return (
    <div>
      <div role="listbox" aria-label="Clipboard history" style={{ display: 'grid', gap: s.clip.pitch - s.clip.height }}>
        {items.slice(0, s.clip.max).map((clip, i) => (
          <Row
            key={clip.id}
            id={`${idBase}-${i}`}
            role="option"
            aria-selected={i === sel}
            tabIndex={-1}
            title={clip.text}
            detail={clip.detail}
            glyph={clip.glyph}
            selected={i === sel}
            onPress={() => onRun?.(clip, i)}
            onContextMenu={(e) => onMenu?.(e, clip)}
            style={{ minHeight: s.clip.height }}
          />
        ))}
      </div>
      <KeyHint
        keys={[
          ['Enter', 'paste'],
          ['Delete', 'forget'],
        ]}
      />
    </div>
  );
}

function EmptyClip() {
  return (
    <div
      style={{
        height: s.note * 2,
        display: 'flex',
        flexDirection: 'column',
        alignItems: 'center',
        justifyContent: 'center',
        gap: 2,
        textAlign: 'center',
      }}
    >
      <span style={{ fontSize: 13, fontWeight: 700 }}>The clipboard is empty</span>
      <span style={{ fontSize: 12, color: 'var(--isla-inkDim)' }}>What you copy shows up here for an hour.</span>
    </div>
  );
}
