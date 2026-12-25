// One screen on its desk: the wallpaper, the card, the greeter's power menu, a toast, and what is left once the card has gone.
import { Button } from '../kit/buttons/Button.jsx';
import { Toast, toastSpec } from '../kit/feedback/Toast.jsx';
import { glyphs } from '../kit/core/glyphs.js';
import { ContextMenu } from '../kit/menu/ContextMenu.jsx';
import { personOf, phaseOf } from './data/session-state.js';
import { powerItems } from './parts/PowerMenu.jsx';
import { Wallpaper } from './parts/Wallpaper.jsx';
import { SessionCard } from './SessionCard.jsx';
import spec from './session.spec.json';

export const deskSpec = spec.desk;

function Gone({ state, onReset }) {
  const greeter = state.mode === 'greeter';
  return (
    <div
      style={{
        position: 'absolute',
        left: 0,
        right: 0,
        bottom: 40,
        display: 'grid',
        justifyItems: 'center',
        gap: 12,
        color: 'var(--isla-ink)',
      }}
    >
      <span style={{ fontSize: 15, fontWeight: 700 }}>
        {greeter ? `Starting ${personOf(state.user).name}'s session` : 'Unlocked'}
      </span>
      <span style={{ fontSize: 13, color: 'var(--isla-inkDim)' }}>
        {greeter ? 'The desktop opens here.' : 'The windows are back where you left them.'}
      </span>
      {onReset ? (
        <Button size="sm" glyph={glyphs.reload} onPress={onReset}>
          {greeter ? 'Back to sign in' : 'Lock again'}
        </Button>
      ) : null}
    </div>
  );
}

// `state`, `time`, `history`, `act`, `live` (false for a still), `stage`.
export function SessionScreen({ state, time, history, act, live, stage }) {
  const phase = phaseOf(state, time);
  const gone = phase.leave >= 1;
  const toast = state.toast && time - state.toast.at < toastSpec.dwell + 0.4 && time >= state.toast.at;
  return (
    <div
      ref={stage}
      onKeyDown={(e) => e.key === 'Escape' && act.escape()}
      style={{
        position: 'relative',
        width: deskSpec.width,
        height: deskSpec.height,
        overflow: 'hidden',
        borderRadius: 12,
        fontFamily: 'inherit',
      }}
    >
      <Wallpaper dim={1 - phase.leave} />
      {gone ? null : (
        <div style={{ position: 'absolute', inset: 0, display: 'grid', placeItems: 'center' }}>
          <SessionCard state={state} time={time} history={history} act={act} live={live} />
        </div>
      )}
      {gone ? <Gone state={state} onReset={live ? act.reset : undefined} /> : null}
      <ContextMenu
        open={Boolean(state.menu)}
        x={state.menu?.x}
        y={state.menu?.y}
        bounds={deskSpec}
        items={powerItems(act.power)}
        label="Power"
        onClose={act.closeMenu}
      />
      <div
        style={{
          position: 'absolute',
          left: 0,
          right: 0,
          bottom: 28,
          display: 'grid',
          justifyItems: 'center',
          pointerEvents: 'none',
        }}
      >
        <Toast shown={Boolean(toast)} text={state.toast?.text ?? ''} glyph={glyphs.information} />
      </div>
    </div>
  );
}
