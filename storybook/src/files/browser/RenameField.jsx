// The rename field in place of an item's name: the stem preselected, Enter keeps, Escape cancels, leaving keeps, and a clash or a slash said under it before Enter can fail.
import { useEffect, useRef } from 'react';
import { stemOf } from '../data/format.js';

// RenameField.qml: radius 7, the `input` fill, a 1 px accent border, 14
// px; the stem before the last dot preselected. Proposed: the problem
// (an empty name, a slash, a name already here) shows under the field in
// the danger ink as it is typed, and Enter does nothing until it is fixed.
export const renameSpec = { radius: 7, border: 1, text: 14, padX: 6, height: 26 };

export function renameProblem(text, siblings, self) {
  const t = text.trim();
  if (!t) return 'A name is needed';
  if (t.includes('/')) return 'Names cannot hold a slash';
  if (siblings.some((i) => i.id !== self && i.name.toLowerCase() === t.toLowerCase())) return `${t} is already here`;
  return null;
}

function Problem({ text, center }) {
  return (
    <span
      role="alert"
      style={{
        position: 'absolute',
        top: '100%',
        marginTop: 4,
        ...(center ? { left: '50%', transform: 'translateX(-50%)' } : { left: 0 }),
        padding: '3px 8px',
        borderRadius: 8,
        background: 'var(--isla-overlay)',
        border: '1px solid var(--isla-line)',
        color: 'var(--isla-danger)',
        fontSize: 12,
        whiteSpace: 'nowrap',
        zIndex: 3,
      }}
    >
      {text}
    </span>
  );
}

// A still: the text with its stem shown selected, as the field opens.
function Shown({ text, selected }) {
  const stem = stemOf(text);
  return (
    <span style={{ whiteSpace: 'pre' }}>
      {selected ? <span style={{ background: 'var(--isla-accentTint)', borderRadius: 2 }}>{stem}</span> : stem}
      {text.slice(stem.length)}
      {selected ? null : (
        <span
          style={{
            display: 'inline-block',
            width: 1.5,
            height: 16,
            marginLeft: 1,
            verticalAlign: -3,
            background: 'var(--isla-accent)',
          }}
        />
      )}
    </span>
  );
}

// `text`, `siblings` (the folder's items), `self` (the id), `center`
// (in the grid), `selected` (a still shows the stem selected), `act`
// ({renameText, commit, cancel}): live when act.renameText is given.
export function RenameField({ text, siblings, self, center = false, selected = false, act = {} }) {
  const s = renameSpec;
  const input = useRef(null);
  const live = Boolean(act.renameText);
  useEffect(() => {
    if (!live || !input.current) return;
    input.current.focus();
    input.current.setSelectionRange(0, stemOf(input.current.value).length);
  }, [live]);
  const problem = renameProblem(text, siblings, self);
  const box = {
    boxSizing: 'border-box',
    height: s.height,
    width: '100%',
    padding: `0 ${s.padX}px`,
    borderRadius: s.radius,
    border: `${s.border}px solid var(--isla-${problem ? 'danger' : 'accent'})`,
    background: 'var(--isla-fill)',
    color: 'var(--isla-ink)',
    font: 'inherit',
    fontSize: s.text,
    textAlign: center ? 'center' : 'left',
    outline: 'none',
    lineHeight: `${s.height - 2}px`,
  };
  const keys = (e) => {
    e.stopPropagation();
    if (e.key === 'Enter') (e.preventDefault(), !problem && act.commit?.());
    if (e.key === 'Escape') (e.preventDefault(), act.cancel?.());
  };
  return (
    <span style={{ position: 'relative', display: 'block', width: '100%' }}>
      {live ? (
        <input
          ref={input}
          aria-label="New name"
          aria-invalid={problem ? true : undefined}
          value={text}
          spellCheck={false}
          onChange={(e) => act.renameText(e.target.value)}
          onKeyDown={keys}
          onBlur={() => (problem ? act.cancel?.() : act.commit?.())}
          onClick={(e) => e.stopPropagation()}
          onDoubleClick={(e) => e.stopPropagation()}
          style={box}
        />
      ) : (
        <span role="textbox" aria-label="New name" style={{ ...box, display: 'block', overflow: 'hidden' }}>
          <Shown text={text} selected={selected} />
        </span>
      )}
      {problem ? <Problem text={problem} center={center} /> : null}
    </span>
  );
}
