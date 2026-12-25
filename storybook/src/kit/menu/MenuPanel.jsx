// One panel of the context menu (shell/ui/MenuPanel.qml): rows with a glyph, text, shortcut or submenu chevron, separators and section headers.
import { Glyph } from '../../pill/content/bits.jsx';
import { glyphs } from '../core/glyphs.js';
import { menuSpec as s, selectable } from './menu-model.js';

const leadOf = (items) => items.some((item) => item.glyph != null || item.checked != null);

function Lead({ item, ink }) {
  const code = item.checked != null ? (item.checked ? glyphs.check : null) : item.glyph;
  if (code == null) return null;
  const color = item.checked ? 'var(--isla-accent)' : ink;
  return (
    <span
      aria-hidden="true"
      style={{
        position: 'absolute',
        left: s.glyphX,
        top: 0,
        bottom: 0,
        width: s.glyphBox,
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'center',
      }}
    >
      <Glyph code={code} size={s.glyph} color={color} />
    </span>
  );
}

// The trailing part: the submenu chevron, or the shortcut in 11 px faint
// ink that brightens to inkDim on the lit row (MenuPanel.qml).
function Trail({ item, lit, disabled }) {
  const off = 'var(--isla-inkDisabled)';
  if (item.sub)
    return (
      <Glyph
        code={glyphs.chevronRight}
        size={s.chevron}
        color={disabled ? off : lit ? 'var(--isla-ink)' : 'var(--isla-inkDim)'}
      />
    );
  if (!item.shortcut) return null;
  return (
    <span
      style={{
        fontSize: s.shortcut,
        color: disabled ? off : lit ? 'var(--isla-inkDim)' : 'var(--isla-inkFaint)',
        fontVariantNumeric: 'tabular-nums',
        letterSpacing: 0.2,
      }}
    >
      {item.shortcut}
    </span>
  );
}

function roleOf(item) {
  if (item.checked != null) return 'menuitemcheckbox';
  return 'menuitem';
}

function MenuRow({ id, item, lit, lead, onLight, onTrigger }) {
  const enabled = selectable(item);
  // A disabled row takes the theme's disabled ink (3:1 on the sheet) in place
  // of a faded copy of its own colour, which left a danger row such as Quit
  // at about 1.9:1 on the light overlay.
  const ink = !enabled ? 'var(--isla-inkDisabled)' : item.danger ? 'var(--isla-danger)' : 'var(--isla-ink)';
  const face = item.danger ? 'var(--isla-dangerTint)' : 'var(--isla-selected)';
  return (
    <div
      id={id}
      role={roleOf(item)}
      aria-checked={item.checked != null ? Boolean(item.checked) : undefined}
      aria-haspopup={item.sub ? 'menu' : undefined}
      aria-disabled={enabled ? undefined : true}
      onPointerMove={() => enabled && !lit && onLight()}
      onClick={() => enabled && onTrigger()}
      style={{
        position: 'relative',
        height: s.row,
        borderRadius: s.rowRadius,
        display: 'flex',
        alignItems: 'center',
        gap: 12,
        paddingLeft: lead ? s.glyphX + s.glyphBox + 8 : 12,
        paddingRight: s.right,
        background: lit && enabled ? face : 'transparent',
        color: ink,
        cursor: enabled ? 'default' : 'not-allowed',
      }}
    >
      <Lead item={item} ink={!enabled || item.danger ? ink : 'var(--isla-inkDim)'} />
      <span
        style={{
          flex: 1,
          minWidth: 0,
          fontSize: s.text,
          whiteSpace: 'nowrap',
          overflow: 'hidden',
          textOverflow: 'ellipsis',
        }}
      >
        {item.text}
      </span>
      <Trail item={item} lit={lit && enabled} disabled={!enabled} />
    </div>
  );
}

function Rule() {
  return (
    <div role="separator" style={{ height: s.separator, display: 'flex', alignItems: 'center', padding: '0 8px' }}>
      <span style={{ flex: 1, height: 1, background: 'var(--isla-line)' }} />
    </div>
  );
}

function Header({ text }) {
  return (
    <div
      style={{
        height: s.header,
        display: 'flex',
        alignItems: 'flex-end',
        padding: '0 12px 4px',
        fontSize: 11,
        fontWeight: 700,
        color: 'var(--isla-inkFaint)',
        letterSpacing: 0.3,
      }}
    >
      {text}
    </div>
  );
}

// `items`, `lit` (the lit row index), `idBase` (for aria-activedescendant),
// `onLight(i)` and `onTrigger(i)`. Positioned and animated by ContextMenu.
export function MenuPanel({ items, lit, idBase, label, onLight, onTrigger, style, ...rest }) {
  const lead = leadOf(items);
  return (
    <div
      role="menu"
      aria-label={label}
      aria-activedescendant={lit >= 0 ? `${idBase}-${lit}` : undefined}
      {...rest}
      style={{
        position: 'absolute',
        width: s.width,
        padding: s.padding,
        boxSizing: 'border-box',
        borderRadius: s.radius,
        background: 'var(--isla-overlay)',
        boxShadow: 'inset 0 0 0 1px var(--isla-line), 0 12px 32px var(--isla-shadow)',
        outline: 'none',
        userSelect: 'none',
        ...style,
      }}
    >
      {items.map((item, i) => {
        const key = `${i}-${item.text ?? item.header ?? 'rule'}`;
        if (item.separator) return <Rule key={key} />;
        if (item.header) return <Header key={key} text={item.header} />;
        return (
          <MenuRow
            key={key}
            id={`${idBase}-${i}`}
            item={item}
            lit={lit === i}
            lead={lead}
            onLight={() => onLight(i)}
            onTrigger={() => onTrigger(i)}
          />
        );
      })}
    </div>
  );
}
