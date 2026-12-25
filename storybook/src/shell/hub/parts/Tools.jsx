// The hub's tools row: TrayRow.qml (the tray apps in a raised pill on the left) and PanelTools.qml (capture, search, features, settings and power on the right).
import { CircleButton } from '../../../kit/buttons/CircleButton.jsx';
import { glyphs } from '../../../kit/core/glyphs.js';
import { HoverTip, useHoverTip } from '../../../kit/feedback/Tooltip.jsx';
import { Badge } from '../../../kit/identity/Badge.jsx';
import { hubSpec } from '../hub-layout.js';

const s = hubSpec.tools;

// PanelTools.qml:78-131, with the shortcut each tip names.
export const panelTools = [
  { id: 'capture', title: 'Capture', hint: 'Print', glyph: glyphs.capture },
  { id: 'search', title: 'Search apps', hint: 'Super', glyph: glyphs.search },
  { id: 'features', title: 'Features', hint: 'Super+/', glyph: glyphs.compassOutline },
  { id: 'settings', title: 'Settings', hint: 'Super+Shift+,', glyph: glyphs.settings },
  { id: 'power', title: 'Power', hint: 'Lock, sleep, restart', glyph: glyphs.power },
];

// The Features dot (PanelTools.qml:104-112): 6 px accent, 4 in from the
// corner. The badge slot sits at (-4, -6), so it is moved in by (8, 10).
const featuresDot = <Badge dot label="New features" style={{ transform: 'translate(-10px, 8px)' }} />;

// TrayRow.qml:29-178: a raised pill, the buttons 30 with 18 icons, 2
// apart, 8 in from the left; empty, a 13 inkFaint line.
function TrayPill({ apps, width, onOpen, onMenu, item, bind }) {
  const t = s.tray;
  const w = apps.length ? 2 * t.inset + apps.length * t.button + (apps.length - 1) * t.spacing : width;
  return (
    <div
      role="group"
      aria-label="Tray"
      style={{
        position: 'relative',
        width: w,
        height: hubSpec.tray,
        borderRadius: hubSpec.tray / 2,
        background: 'var(--isla-raised)',
        display: 'flex',
        alignItems: 'center',
        gap: t.spacing,
        padding: `0 ${t.inset}px`,
        boxSizing: 'border-box',
      }}
    >
      {apps.length ? (
        apps.map((app, i) => (
          <CircleButton
            key={app.id}
            glyph={app.glyph}
            label={app.name}
            size={t.button}
            variant="quiet"
            onPress={() => onOpen?.(app)}
            onContextMenu={(e) => onMenu?.(e, app)}
            {...bind(`tray-${app.id}`, { title: app.name })}
            {...item(i)}
          />
        ))
      ) : (
        <span style={{ fontSize: 13, color: 'var(--isla-inkFaint)', paddingLeft: 4 }}>No tray apps running</span>
      )}
    </div>
  );
}

// `tray` apps, `fresh` (the Features dot), `onTray(app)`, `onTrayMenu(e,
// app)`, `onTool(id)`, `trayItem(i)` and `toolItem(i)` roving props,
// `menuOpen` hides the tip.
export function Tools({
  tray,
  width,
  fresh = true,
  onTray,
  onTrayMenu,
  onTool,
  trayItem = () => ({}),
  toolItem = () => ({}),
  menuOpen = false,
}) {
  const tips = useHoverTip();
  const toolsW = panelTools.length * s.button + (panelTools.length - 1) * s.spacing;
  return (
    <div
      ref={tips.group}
      style={{
        position: 'relative',
        width,
        height: hubSpec.tray,
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'space-between',
      }}
    >
      <TrayPill
        apps={tray}
        width={width - toolsW - 12}
        onOpen={onTray}
        onMenu={(e, app) => {
          tips.hide();
          onTrayMenu?.(e, app);
        }}
        item={trayItem}
        bind={tips.bind}
      />
      <div role="toolbar" aria-label="Tools" style={{ display: 'flex', gap: s.spacing }}>
        {panelTools.map((tool, i) => (
          <CircleButton
            key={tool.id}
            glyph={tool.glyph}
            label={tool.title}
            size={s.button}
            variant="quiet"
            badge={tool.id === 'features' && fresh ? featuresDot : undefined}
            onPress={() => onTool?.(tool.id)}
            {...tips.bind(tool.id, { title: tool.title, hint: tool.hint })}
            {...toolItem(i)}
          />
        ))}
      </div>
      <HoverTip tip={tips.tip} shown={tips.shown && !menuOpen} />
    </div>
  );
}
