// The hub's apps (shell/panel/hub/AppGrid.qml): 32 px round buttons on a raised pill, a count badge, a running dot, one hover tip for the row and a right click menu on every app.
import { FocusRing, StateFills, bare } from '../../../kit/core/Layers.jsx';
import { mergeHandlers, usePressable } from '../../../kit/core/use-press.js';
import { useTween } from '../../../kit/core/use-track.js';
import { HoverTip, useHoverTip } from '../../../kit/feedback/Tooltip.jsx';
import { AppIcon } from '../../../kit/identity/AppIcon.jsx';
import { Badge } from '../../../kit/identity/Badge.jsx';
import { appGeometry, hubSpec } from '../hub-layout.js';

const a = hubSpec.apps;

// AppGrid.qml:85-181: the hover fill on the circle, the 20 px icon in ink,
// the 4 px inkDim running dot 5 above the bottom (fading 160 ms), the
// accent badge at the top right ringed in raised. `hidden` keeps its place
// while the icon flies out in the launch (proposed).
export function AppButton({ app, hidden = false, onOpen, onMenu, tip = {}, ...rest }) {
  const { handlers, look } = usePressable({}, 'circle');
  const dot = useTween(Boolean(app.running), 160);
  return (
    <button
      type="button"
      aria-label={`${app.name}${app.running ? ', running' : ''}`}
      data-app={app.id}
      onClick={(e) => onOpen?.(app, e.currentTarget)}
      onContextMenu={(e) => onMenu?.(e, app)}
      {...mergeHandlers(handlers, tip)}
      {...rest}
      style={{
        ...bare,
        position: 'relative',
        width: a.diameter,
        height: a.diameter,
        borderRadius: '50%',
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'center',
        transform: `scale(${look.scale})`,
        cursor: 'pointer',
      }}
    >
      <StateFills hover={look.hover} press={look.press} radius="50%" />
      <span style={{ display: 'flex', opacity: hidden ? 0 : 1 }}>
        <AppIcon app={app} size={a.diameter} variant="mono" />
      </span>
      {dot > 0.001 ? (
        <span
          aria-hidden="true"
          style={{
            position: 'absolute',
            left: '50%',
            bottom: 3,
            width: 4,
            height: 4,
            marginLeft: -2,
            borderRadius: 2,
            background: 'var(--isla-inkDim)',
            opacity: dot,
          }}
        />
      ) : null}
      {app.badge ? (
        <span style={{ position: 'absolute', top: -6, right: -8 }}>
          <Badge size="sm" count={app.badge} label={`${app.badge} new in ${app.name}`} />
        </span>
      ) : null}
      <FocusRing level={look.focus} radius={a.diameter / 2} />
    </button>
  );
}

// `apps`, `width`, `launching` (the id flying out), `onOpen(app, el)`,
// `onMenu(event, app)`, `item(i)` roving props, `shortcut(i)` hint text.
export function AppGrid({ apps, width, launching, onOpen, onMenu, item = () => ({}), menuOpen = false }) {
  const geo = appGeometry(apps.length, width);
  const tips = useHoverTip();
  const shown = tips.shown && !menuOpen;
  return (
    <div ref={tips.group} style={{ position: 'relative', width, height: geo.height }}>
      <div
        aria-hidden="true"
        style={{
          position: 'absolute',
          inset: 0,
          borderRadius: Math.min(geo.height / 2, a.radiusMax),
          background: 'var(--isla-raised)',
        }}
      />
      <div
        role="group"
        aria-label="Apps"
        style={{
          position: 'absolute',
          left: a.inset,
          top: a.inset,
          display: 'grid',
          gridTemplateColumns: `repeat(${geo.cols}, ${a.diameter}px)`,
          gap: a.spacing,
        }}
      >
        {apps.map((app, i) => (
          <AppButton
            key={app.id}
            app={app}
            hidden={launching === app.id}
            onOpen={onOpen}
            onMenu={(e, which) => {
              tips.hide();
              onMenu?.(e, which);
            }}
            tip={tips.bind(app.id, { title: app.name, hint: `Super+${i + 1}` })}
            {...item(i)}
          />
        ))}
      </div>
      <HoverTip tip={tips.tip} shown={shown} />
    </div>
  );
}
