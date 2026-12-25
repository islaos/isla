// The story wrapper all four chat apps share: a history over chatBase, the island panel on its desk, the page, its right click menu, its toast and a caption; handlers only when the story is interactive.
import { useRef } from 'react';
import { useHistory } from '../../../clock/history.js';
import { Hint } from '../../../kit/core/Specimen.jsx';
import { Toast, toastSpec } from '../../../kit/feedback/Toast.jsx';
import { ContextMenu } from '../../../kit/menu/ContextMenu.jsx';
import { Desk } from '../../../shell/launch/Island.jsx';
import spec from '../../../pill/pill.spec.json';
import { chatBase } from '../chat-model.js';
import { panelBody } from '../chat-spec.js';
import { menuItemsOf } from '../menus.js';
import { chatAct, chatKeys } from './chat-act.js';
import { Panel } from './Panel.jsx';

function ToastLayer({ state: st, time, top, act }) {
  const t = st.toast;
  if (!t) return null;
  const dwell = st.undo ? toastSpec.actionDwell : toastSpec.dwell;
  const shown = time >= t.at && time - t.at < dwell;
  return (
    <div
      style={{
        position: 'absolute',
        top,
        left: 0,
        right: 0,
        display: 'flex',
        justifyContent: 'center',
        zIndex: 3,
        pointerEvents: shown ? 'auto' : 'none',
      }}
    >
      <Toast
        key={t.at}
        shown={shown}
        appear
        text={t.text}
        glyph={t.glyph}
        action={st.undo && act.undo ? { label: 'Undo', onPress: act.undo } : undefined}
      />
    </div>
  );
}

// The desk around a panel: the island's shoulders and 24 px each side,
// and room under it for the toast.
export function deskOf(app) {
  const body = panelBody(app);
  return { width: body.w + 2 * spec.shape.shoulder + 48, height: body.h + 64 };
}

// `app` and `name`; `Page` renders the app ({history, time, state, act});
// `script` [{at, state}] patches over chatBase; `interactive`; `extend(act,
// st)` adds the app's own handlers; `options` {thread, escCloses,
// foldable} tune the shared ones; `caption` under the desk.
export function ChatStory({ app, name, Page, script, interactive = false, extend, options = {}, caption }) {
  const { history, time, state, send } = useHistory(script);
  const stage = useRef(null);
  let act = {};
  if (interactive) {
    const base = { ...chatAct(state, send, stage), ...options };
    act = { ...base, ...(extend ? extend(base, state) : {}) };
  }
  const desk = deskOf(app);
  const close = (e) => e.target === e.currentTarget && state.open && act.closeApp?.();
  return (
    <div style={{ display: 'grid', gap: 14, justifyItems: 'center', paddingBottom: 16 }}>
      <Desk height={desk.height} style={{ width: desk.width, margin: '0 auto', borderRadius: 18 }}>
        <div
          ref={stage}
          onPointerDown={close}
          onKeyDown={chatKeys(state, act)}
          style={{ position: 'absolute', inset: 0 }}
        >
          <Panel app={app} name={name} history={history} time={time} state={state} onOpen={act.openApp}>
            <Page history={history} time={time} state={state} act={act} />
          </Panel>
          <ToastLayer state={state} time={time} top={panelBody(app).h + 14} act={act} />
          <ContextMenu
            open={Boolean(state.menu)}
            x={state.menu?.x}
            y={state.menu?.y}
            bounds={state.menu?.bounds}
            items={menuItemsOf(state, options)}
            label={state.menu?.kind === 'chat' ? 'Chat actions' : 'Message actions'}
            onTrigger={act.trigger}
            onClose={act.closeMenu}
          />
        </div>
      </Desk>
      {caption ? <Hint>{caption}</Hint> : null}
    </div>
  );
}

// A script over chatBase: `base` the app's starting state, then `patch`,
// then `steps`.
export const chatScript = (base, patch = {}, steps = []) => [
  { at: 0, state: { ...chatBase, ...base, ...patch } },
  ...steps,
];

// A scripted menu at (`x`, `y`) on the desk of `app`.
export const menuOn = (app, kind, id, x, y, extra = {}) => ({ kind, id, x, y, bounds: deskOf(app), ...extra });

// A scripted flow over chatBase: `steps` [[at, patch | (st, at) => patch]],
// each function given the state folded so far, so a flow can reuse the
// model's patches (openChat, sendText, receive, toggleReaction).
export function chatFlow(base, patch = {}, steps = []) {
  let st = { ...chatBase, ...base, ...patch };
  const script = [{ at: 0, state: st }];
  for (const [at, step] of steps) {
    const next = typeof step === 'function' ? step(st, at) : step;
    st = { ...st, ...next };
    script.push({ at, state: next });
  }
  return script;
}
