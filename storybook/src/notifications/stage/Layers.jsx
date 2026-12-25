// The pieces NotifStage lays on the island: the resting pill, a scaling view layer and the toast.
import { useRef } from 'react';
import { FocusRing, bare } from '../../kit/core/Layers.jsx';
import { glyphs } from '../../kit/core/glyphs.js';
import { usePressable } from '../../kit/core/use-press.js';
import { Toast, toastSpec } from '../../kit/feedback/Toast.jsx';
import { Glyph } from '../../pill/content/bits.jsx';
import { notifSpec } from '../data/notif-model.js';

// The pill at rest: the clock, Do not disturb's glyph beside it when on;
// a press opens the panel (proposed here; today the panel opens from Home).
export function Rest({ st, on }) {
  const { handlers, look } = usePressable({}, 'capsule');
  return (
    <button
      type="button"
      aria-label={`9:41${st.dnd ? ', Do not disturb on' : ''}. Open notifications`}
      onClick={on}
      {...handlers}
      style={{
        ...bare,
        position: 'absolute',
        inset: 0,
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'center',
        gap: 6,
        cursor: 'pointer',
        borderRadius: 16,
        transform: `scale(${look.scale})`,
      }}
    >
      <span style={{ fontSize: 14, fontWeight: 700, color: 'var(--isla-ink)', fontVariantNumeric: 'tabular-nums' }}>
        {notifSpec.rest.clock}
      </span>
      {st.dnd ? <Glyph code={glyphs.bellOff} size={14} color="var(--isla-inkDim)" /> : null}
      <FocusRing level={look.focus} radius={14} offset={-2} />
    </button>
  );
}

export function Layer({ k, width, body, children, inert }) {
  if (k <= 0.001) return null;
  return (
    <div
      inert={inert ? true : undefined}
      style={{
        position: 'absolute',
        top: 0,
        left: width ? (body.w - width) / 2 : 0,
        width: width ?? body.w,
        height: '100%',
        opacity: k,
        transform: `scale(${0.96 + 0.04 * k})`,
        transformOrigin: 'top center',
      }}
    >
      {children}
    </div>
  );
}

export function ToastLayer({ st, time, top, undo }) {
  const last = useRef(null);
  if (st.toast) last.current = { ...st.toast, undo: Boolean(st.undo) };
  const t = last.current;
  if (!t) return null;
  const dwell = t.undo ? toastSpec.actionDwell : toastSpec.dwell;
  const shown = Boolean(st.toast) && time >= t.at && time - t.at < dwell;
  return (
    <div
      style={{
        position: 'absolute',
        top,
        left: 0,
        right: 0,
        display: 'flex',
        justifyContent: 'center',
        zIndex: 4,
        pointerEvents: shown ? 'auto' : 'none',
      }}
    >
      <Toast
        shown={shown}
        text={t.text}
        glyph={t.glyph}
        action={t.undo ? { label: 'Undo', onPress: undo ?? (() => {}) } : undefined}
      />
    </div>
  );
}
