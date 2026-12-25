// One Isla island on the master history: every view and app drawn from the area's own components, driven by the shell's, the notification engine's and the open app's handlers.
import { useMemo, useRef } from 'react';
import { CircleButton } from '../../kit/buttons/CircleButton.jsx';
import { glyphs } from '../../kit/core/glyphs.js';
import { ContextMenu } from '../../kit/menu/ContextMenu.jsx';
import { StackPeek } from '../../notifications/banner/NoteGlance.jsx';
import { notifSizeOf } from '../../notifications/data/notif-model.js';
import { restSizeAt } from '../../shell/closed/ClosedIsland.jsx';
import { now } from '../../shell/data/fixtures.js';
import { restProps } from '../../shell/flows/Shell.jsx';
import { hubSize } from '../../shell/hub/Hub.jsx';
import { islandAt } from '../../shell/launch/Island.jsx';
import { launcherSize } from '../../shell/launcher/launcher-model.js';
import { useIslaTheme } from '../../theme/IslaTheme.jsx';
import { controlApp, registry } from '../apps.jsx';
import { masterSend, ownerOf, project, subSend } from '../state.js';
import { escapeLayer, shortcutRun } from './commands.js';
import { useAppFocus, useDemoSample, useLauncherCaret, useShortcuts } from './effects.js';
import { Footer } from './Footer.jsx';
import { IslandLayers } from './IslandLayers.jsx';
import { backSpec, pickToast, ToastHost } from './layers.jsx';
import { pickMenu } from './pick-menu.js';
import { playAct } from './play-act.js';
import { stageTimes } from './times.js';
import { useNotifAct } from './use-notif-act.js';

export function Stage({ tl, time, m, send, variant, demo, focused }) {
  const { fonts } = useIslaTheme();
  const stage = useRef(null);
  const lastToast = useRef(null);
  const live = useRef({});
  const msend = useMemo(() => masterSend(send), [send]);

  const { act, openApp } = playAct(m, msend, stage);
  const { notif, nSend, nAct } = useNotifAct(m, msend, stage);

  // The pill's own pointer handlers: at rest, restProps (hover, click, right and middle click); over a notification glance, middle click goes Home (the glance leaves); elsewhere only the browser's menu is kept out.
  const quiet = (e) => {
    if (!e.target.closest('input, textarea, [contenteditable="true"]')) e.preventDefault();
  };
  const glanceUp = m.view === 'notif' && notif.view === 'glance';
  const pillProps =
    m.view === 'rest'
      ? restProps(m, act)
      : {
          onContextMenu: quiet,
          ...(glanceUp
            ? {
                onMouseDown: (e) => e.button === 1 && e.preventDefault(),
                onAuxClick: (e) => e.button === 1 && nSend({ view: 'rest', hold: false, menu: null }),
              }
            : {}),
        };

  // The open app.
  const appId = m.app ? ownerOf(m.app) : null;
  const def = appId ? registry[appId] : null;
  const p = def ? project(appId, m) : null;
  const aSend = useMemo(() => (appId ? subSend(msend, appId) : null), [msend, appId]);
  const aAct = def ? def.act(p, aSend, stage) : null;

  const rest = restSizeAt(tl, fonts.font, now.clock);
  const sizeOf = (st, t) => {
    if (st.view === 'app') return registry[ownerOf(st.app)].size(project(ownerOf(st.app), st), fonts.font);
    if (st.view === 'hub') return hubSize(st);
    if (st.view === 'launcher') return launcherSize(st);
    if (st.view === 'notif') return notifSizeOf(st.sub.notif, t);
    return rest(t);
  };
  const body = islandAt(tl, time, sizeOf);
  const w = body.w;
  const t = stageTimes(tl, time, notif);

  const appToast = def ? def.toast(p, time) : null;
  const toastPick = pickToast(
    [
      { toast: m.toast, undo: Boolean(m.undo), onUndo: act.undo },
      { toast: notif.toast, undo: Boolean(notif.undo), onUndo: nAct.undo },
      { toast: appToast, undo: Boolean(appToast?.undo), onUndo: aAct?.undo },
    ],
    time,
    lastToast,
  );

  const menu = pickMenu({ m, notif, p, def, act, nAct, aAct, msend, openApp });
  live.current = {
    m,
    act,
    nAct,
    def,
    p,
    aAct,
    run: shortcutRun(live, msend, openApp),
    escape: escapeLayer(live),
    menuOpen: menu.open,
  };

  const sample = useDemoSample({ demo, stage, m, live, msend });
  useShortcuts(live);
  useAppFocus(stage, m);
  useLauncherCaret(stage, m);

  const stageKeys = (e) => {
    if (e.key === 'Escape' || m.view !== 'app' || !def) return;
    def.keys(p, aAct)(e);
  };
  const outside = (e) => {
    if (e.target !== e.currentTarget) return;
    if (m.view === 'hub' || m.view === 'launcher') act.open('rest');
    else if (m.view === 'app') act.back();
    else if (m.view === 'notif' && notif.view === 'banner') nAct.banner.close();
  };

  const apps = [...m.apps, controlApp];
  return (
    <>
      <div
        ref={stage}
        tabIndex={-1}
        onPointerDown={outside}
        onKeyDown={stageKeys}
        style={{ position: 'absolute', inset: 0, outline: 'none' }}
      >
        <StackPeek count={notif.stack?.length ?? 0} body={body} shown={m.view === 'notif' ? t.peek : 0} />
        <IslandLayers
          tl={tl}
          time={time}
          m={m}
          act={act}
          notif={notif}
          nAct={nAct}
          body={body}
          pillProps={pillProps}
          def={def}
          p={p}
          appId={appId}
          aAct={aAct}
          apps={apps}
          t={t}
        />
        {t.backK > 0.001 ? (
          <div
            style={{
              position: 'absolute',
              top: backSpec.top,
              left: `calc(50% - ${w / 2 + backSpec.size + backSpec.gap + 9}px)`,
              zIndex: 3,
              opacity: t.backK,
              transform: `translateX(${(1 - t.backK) * 10}px)`,
              pointerEvents: m.view === 'app' ? 'auto' : 'none',
            }}
          >
            <CircleButton glyph={glyphs.chevronLeft} label="Back to the hub" size={backSpec.size} onPress={act.back} />
          </div>
        ) : null}
        <ToastHost pick={toastPick} time={time} top={body.h + 14} />
        <ContextMenu
          open={menu.open}
          x={menu.spot?.x}
          y={menu.spot?.y}
          bounds={menu.spot?.bounds}
          items={menu.items}
          label={menu.label}
          onTrigger={menu.onTrigger}
          onClose={menu.onClose}
        />
      </div>
      <Footer demo={demo} m={m} msend={msend} variant={variant} focused={focused} sample={sample} />
    </>
  );
}
