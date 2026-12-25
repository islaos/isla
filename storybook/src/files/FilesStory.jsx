// The story wrapper every Files and Viewer screen shares: one history over filesBase, the island sized for the pill, the Files app or the Viewer, each view revealed in story time, the right click menus, the toast and the keyboard.
import { useRef } from 'react';
import { useHistory } from '../clock/history.js';
import { ContextMenu } from '../kit/menu/ContextMenu.jsx';
import { changesOf } from '../pill/motion/deck.js';
import { revealAt } from '../pill/motion/tween.js';
import { Section } from '../shell/hub/parts/Section.jsx';
import { useIslaTheme } from '../theme/IslaTheme.jsx';
import { clockedToast } from '../calendar/compose/Overlays.jsx';
import { IslandStage } from '../calendar/parts/IslandStage.jsx';
import { FilesApp } from './browser/FilesApp.jsx';
import { filesBase, filesSizer, glanceSpec, glanceWidth, itemOf, shownOf } from './data/files-state.js';
import { filesAct } from './files-act.js';
import { filesKeys } from './files-keys.js';
import { backgroundMenu, itemMenu, viewMenu } from './sheets/file-menu.js';
import { GlancePill } from './viewer/GlancePill.jsx';
import { ViewerApp } from './viewer/ViewerApp.jsx';
import { viewerSpec } from './viewer/viewer-geometry.js';

// The shell keeps a view mounted until its 300 ms fade out ends.
const alive = (history, time, view) =>
  revealAt(
    changesOf(history, (s) => s.view === view),
    time,
    { inDuration: 1, outDuration: 300 },
  ) > 0;

function Views({ history, time, state: st, body, act }) {
  const on = (v) => alive(history, time, v);
  const pill = itemOf(st, st.open ?? 'lighthouse');
  return (
    <>
      {on('rest') ? (
        <Section
          changes={changesOf(history, (s) => s.view === 'rest')}
          time={time}
          delay={60}
          x={0}
          y={0}
          width={body.w}
          height={glanceSpec.height}
          origin="top"
          fromScale={0.97}
        >
          <GlancePill item={pill} width={body.w} />
        </Section>
      ) : null}
      {on('files') ? <FilesApp history={history} time={time} state={st} width={body.w} act={act} /> : null}
      {on('viewer') ? <ViewerApp history={history} time={time} state={st} body={body} act={act} /> : null}
    </>
  );
}

export function menuItems(st) {
  const m = st.menu;
  if (!m) return [];
  if (m.kind === 'view') return viewMenu(st);
  if (m.kind === 'background') return backgroundMenu(st, shownOf(st).length);
  return itemMenu(
    m.ids.map((id) => itemOf(st, id)),
    st.path === 'trash',
  );
}

function Floating({ time, state: st, body, act }) {
  const items = menuItems(st);
  const viewerToast = { top: body.h - viewerSpec.strip - viewerSpec.pad * 2 - 40 };
  return (
    <>
      {st.view === 'viewer' ? clockedToast(time, st, act, viewerToast) : null}
      {st.view === 'rest' ? clockedToast(time, st, act, { top: body.h + 14 }) : null}
      <ContextMenu
        open={items.length > 0}
        x={st.menu?.x}
        y={st.menu?.y}
        bounds={st.menu?.bounds}
        items={items}
        label={items[0]?.header ?? 'Actions'}
        onTrigger={act.trigger}
        onClose={act.closeMenu}
      />
    </>
  );
}

// `script` ([{at, state}] patches over filesBase), `interactive`,
// `height` of the desk, `caption`.
export function FilesStory({ script, interactive = false, height = 720, caption }) {
  const { history, time, state: st, send } = useHistory(script);
  const { fonts } = useIslaTheme();
  const stage = useRef(null);
  const act = interactive ? filesAct(st, send, stage) : {};
  if (interactive) {
    const w = glanceWidth(itemOf(st, st.open ?? 'lighthouse').name, fonts.font);
    act.rest = () =>
      send({
        view: 'viewer',
        open: st.open ?? 'lighthouse',
        from: {
          dx: -w / 2 + glanceSpec.padX,
          y: (glanceSpec.height - glanceSpec.thumb) / 2,
          w: glanceSpec.thumb,
          h: glanceSpec.thumb,
        },
      });
  }
  const rest =
    st.view === 'rest' && act.rest
      ? {
          role: 'button',
          tabIndex: 0,
          'aria-label': `${itemOf(st, st.open ?? 'lighthouse').name}, open`,
          onClick: act.rest,
          onKeyDown: (e) => e.key === 'Enter' && act.rest(),
          style: { cursor: 'pointer' },
        }
      : undefined;
  return (
    <div onKeyDown={interactive ? filesKeys(st, act) : undefined}>
      <IslandStage
        history={history}
        time={time}
        sizeOf={filesSizer(fonts.font)}
        label={st.view === 'viewer' ? 'Viewer' : 'Files'}
        height={height}
        stage={stage}
        bodyProps={rest}
        overlay={(body) => <Floating time={time} state={st} body={body} act={act} />}
        caption={caption}
      >
        {(body) => <Views history={history} time={time} state={st} body={body} act={act} />}
      </IslandStage>
    </div>
  );
}

// A script that starts from filesBase with `patch`, then the `steps`.
export const scriptOf = (patch = {}, steps = []) => [{ at: 0, state: { ...filesBase, ...patch } }, ...steps];

// A still story of Files in `patch`.
export const still = (patch, caption, height) => ({ args: { script: scriptOf(patch), caption, height } });

// A scripted menu of `kind` at (`x`, `y`) on the 1100 x 720 stage.
export const menuAt = (kind, x, y, ids) => ({ kind, ids, x, y, bounds: { width: 1100, height: 720 } });

// The index of `id` in what `patch` shows, for a scripted zoom.
export const indexIn = (patch, id) => shownOf({ ...filesBase, ...patch }).findIndex((i) => i.id === id);
