// The playground's small pieces: a view layer that scales in, the toast host and which toast shows.
import { Toast, toastSpec } from '../../kit/feedback/Toast.jsx';

export const idleNotif = (n) => ({ ...n, view: 'rest', hold: false, menu: null, reply: null, expanded: false });

// The one place a Back button lives: on the desk, left of the island.
export const backSpec = { size: 40, gap: 12, top: 10, delay: 220 };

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

// The toast with the latest start among the master's, the notification
// engine's and the open app's, kept after it fades so it can leave.
export function pickToast(cands, time, last) {
  const live = cands.filter((c) => c.toast && c.toast.at <= time);
  const best = live.sort((a, b) => b.toast.at - a.toast.at)[0];
  if (best) last.current = best;
  return last.current;
}

export function ToastHost({ pick, time, top }) {
  if (!pick) return null;
  const { toast: t, undo, onUndo } = pick;
  const shown = time >= t.at && time - t.at < (undo ? toastSpec.actionDwell : toastSpec.dwell);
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
        key={t.at}
        shown={shown}
        appear
        text={t.text}
        glyph={t.glyph}
        tone={t.tone}
        action={undo && onUndo ? { label: 'Undo', onPress: onUndo } : undefined}
      />
    </div>
  );
}
