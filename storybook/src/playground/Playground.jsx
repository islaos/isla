// The playground: one Isla island that composes every area's own components (the shell, its apps, the notification engine, Settings) on one master history, so a click anywhere runs the same flows the area stories show, in one place.
import { useEffect, useMemo, useRef } from 'react';
import { useHistory } from '../clock/history.js';
import { CircleButton } from '../kit/buttons/CircleButton.jsx';
import { glyphs } from '../kit/core/glyphs.js';
import { Toast, toastSpec } from '../kit/feedback/Toast.jsx';
import { ContextMenu } from '../kit/menu/ContextMenu.jsx';
import { Banner } from '../notifications/banner/Banner.jsx';
import { NoteGlance, StackPeek } from '../notifications/banner/NoteGlance.jsx';
import { notes as noteData } from '../notifications/data/notes.js';
import { notifSizeOf, notifSpec } from '../notifications/data/notif-model.js';
import { noteMenu } from '../notifications/history/notes-menu.js';
import { notifAct } from '../notifications/notif-act.js';
import { clock } from '../clock/clock.js';
import { changesOf } from '../pill/motion/deck.js';
import { stateAt } from '../pill/motion/frame.js';
import { revealAt } from '../pill/motion/tween.js';
import { restSizeAt } from '../shell/closed/ClosedIsland.jsx';
import { now } from '../shell/data/fixtures.js';
import { RestLayer, restProps } from '../shell/flows/Shell.jsx';
import { menuSpot, shellAct } from '../shell/flows/shell-act.js';
import { menuItems, menuPatch, menuTarget, toast } from '../shell/flows/shell-actions.js';
import { HubSheet, hubSize } from '../shell/hub/Hub.jsx';
import { Flier, flightAt } from '../shell/launch/Flier.jsx';
import { Island, islandAt } from '../shell/launch/Island.jsx';
import { Launcher } from '../shell/launcher/Launcher.jsx';
import { launcherSize } from '../shell/launcher/launcher-model.js';
import { IslaTheme, useIslaTheme } from '../theme/IslaTheme.jsx';
import { DemoHints, Wallpaper, demoKinds, useDemoHost, useSeen } from './Demo.jsx';
import { DevPanel } from './DevPanel.jsx';
import { registry, controlApp } from './apps.jsx';
import { shortcutOf } from './keys.js';
import { homeItems, homeTrigger } from './pill-menu.js';
import { arrivalPatch, initialState, masterSend, notifHistory, openPatch, ownerOf, project, projectHistory, schemePatch, subSend, themeOf, timelineOf } from './state.js';

// A view's content stays mounted while it shows and 300 ms after it leaves.
const alive = (history, time, view) => revealAt(changesOf(history, (s) => s.view === view), time, { inDuration: 1, outDuration: 300 }) > 0;

const idleNotif = (n) => ({ ...n, view: 'rest', hold: false, menu: null, reply: null, expanded: false });

// The one place a Back button lives: on the desk, left of the island.
const backSpec = { size: 40, gap: 12, top: 10, delay: 220 };

function Layer({ k, width, body, children, inert }) {
  if (k <= 0.001) return null;
  return (
    <div inert={inert ? true : undefined} style={{ position: 'absolute', top: 0, left: width ? (body.w - width) / 2 : 0, width: width ?? body.w, height: '100%', opacity: k, transform: `scale(${0.96 + 0.04 * k})`, transformOrigin: 'top center' }}>
      {children}
    </div>
  );
}

// The toast with the latest start among the master's, the notification
// engine's and the open app's, kept after it fades so it can leave.
function pickToast(cands, time, last) {
  const live = cands.filter((c) => c.toast && c.toast.at <= time);
  const best = live.sort((a, b) => b.toast.at - a.toast.at)[0];
  if (best) last.current = best;
  return last.current;
}

function ToastHost({ pick, time, top }) {
  if (!pick) return null;
  const { toast: t, undo, onUndo } = pick;
  const shown = time >= t.at && time - t.at < (undo ? toastSpec.actionDwell : toastSpec.dwell);
  return (
    <div style={{ position: 'absolute', top, left: 0, right: 0, display: 'flex', justifyContent: 'center', zIndex: 4, pointerEvents: shown ? 'auto' : 'none' }}>
      <Toast key={t.at} shown={shown} appear text={t.text} glyph={t.glyph} tone={t.tone} action={undo && onUndo ? { label: 'Undo', onPress: onUndo } : undefined} />
    </div>
  );
}

function Stage({ tl, time, m, send, variant, demo, focused }) {
  const { fonts } = useIslaTheme();
  const stage = useRef(null);
  const lastToast = useRef(null);
  const live = useRef({});
  const msend = useMemo(() => masterSend(send), [send]);

  // The master's handlers, then the few the playground replaces so every tile, row and note opens its real app.
  const base = shellAct(m, msend, stage);
  const openApp = (id, from = 'hub', sel = 0, page) => msend((cur) => openPatch(cur, id, from, sel, page));
  const say = (text, glyph = glyphs.openInNew) => msend(toast(text, glyph, 'neutral'));
  const openGlance = (g) => (g?.id === 'calendar' ? openApp('calendar') : say(g ? `Opening ${g.title}` : 'Every glance opens in the full view'));
  const searchTools = { search: () => msend({ view: 'launcher', query: '', sel: 0, menu: null }), settings: () => openApp('settings'), features: () => openApp('control') };
  const launcherRun = (item, i, mode) => {
    if (mode.id === 'apps' && item?.kind === 'app') return openApp(item.id, 'launcher', i);
    if (mode.id === 'apps' && item?.kind === 'setting') return openApp('settings', 'launcher', i, item.id);
    return base.launcher.run(item, i, mode);
  };
  const act = {
    ...base,
    openApp: (a) => openApp(a.id),
    openNote: (n) => (n.target ? openApp(n.target) : say(`Opening ${n.app}`)),
    openGlance,
    tool: (id) => (searchTools[id] ? searchTools[id]() : say(`${id[0].toUpperCase()}${id.slice(1)} opens in its own window`)),
    launcher: { ...base.launcher, run: launcherRun },
    // Hovering the resting pill expands it only when Settings > Island > On hover says Expand.
    hover: (hot) => m.view === 'rest' && m.sub.settings.prefs.hover === 'expand' && msend({ form: hot ? 'full' : 'minimal' }),
    // PillInput.qml: right click opens the glance on screen's menu at the pointer, middle click jumps to Home.
    pillMenu: (e) => (e.preventDefault(), msend({ menu: { kind: 'home', id: 'home', ...menuSpot(e, stage.current) } })),
    pillHome: () => msend({ menu: null }),
    trigger: (item) => {
      const target = menuTarget(m);
      const kind = m.menu?.kind;
      if (item.action === 'open' && kind === 'app') return openApp(target.id);
      if (item.action === 'open' && kind === 'note') return act.openNote(target);
      if (item.action === 'open' && kind === 'glance') return openGlance(target);
      if (item.action === 'run' && kind === 'result') return launcherRun(target, m.sel, { id: 'apps' });
      return msend(menuPatch(m, item.action));
    },
  };

  // The notification engine's handlers over its own sub-state; a click on the glance goes straight to the note's app.
  const notif = m.sub.notif;
  const nSend = useMemo(() => subSend(msend, 'notif'), [msend]);
  const nAct = notifAct(notif, nSend, stage);
  const goThrough = () => {
    const note = noteData[notif.note];
    const target = note?.app === 'system' ? 'settings' : note?.app === 'mail' ? null : note?.app;
    const read = notif.items.map((i) => (i.id === notif.note ? { ...i, unread: false } : i));
    if (!target) return msend((cur) => ({ ...toast('Mail opens in its own window', glyphs.openInNew, 'neutral'), sub: { ...cur.sub, notif: idleNotif({ ...cur.sub.notif, items: read }) } }));
    return msend((cur) => {
      const open = openPatch(cur, target, 'direct');
      return { ...open, sub: { ...open.sub, notif: idleNotif({ ...open.sub.notif, items: read }) } };
    });
  };
  nAct.glance = { ...nAct.glance, open: goThrough };

  // The pill's own pointer handlers: at rest, restProps (hover, click, right and middle click); over a notification glance, middle click goes Home (the glance leaves); elsewhere only the browser's menu is kept out.
  const quiet = (e) => {
    if (!e.target.closest('input, textarea, [contenteditable="true"]')) e.preventDefault();
  };
  const glanceUp = m.view === 'notif' && notif.view === 'glance';
  const pillProps =
    m.view === 'rest'
      ? restProps(m, act)
      : { onContextMenu: quiet, ...(glanceUp ? { onMouseDown: (e) => e.button === 1 && e.preventDefault(), onAuxClick: (e) => e.button === 1 && nSend({ view: 'rest', hold: false, menu: null }) } : {}) };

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
  const fly = flightAt(tl, time);
  const w = body.w;
  const on = (view) => alive(tl, time, view);
  const nTl = notifHistory(tl);
  const nk = (view, delay = 120) => revealAt(changesOf(nTl, (s) => s.view === view), time, { delay, inDuration: 240, outDuration: 110 });
  const fresh = revealAt(changesOf(nTl, (s) => s.note === notif.note), time, { inDuration: 260, outDuration: 1 });
  const peek = revealAt(changesOf(nTl, (s) => s.view === 'glance' && s.stack.length > 0), time, { delay: 160, inDuration: 220, outDuration: 120 });
  const backK = revealAt(changesOf(tl, (s) => s.view === 'app'), time, { delay: backSpec.delay, inDuration: 200, outDuration: 110 });

  // One menu: the master's, then the notification's, then the open app's.
  const appMenu = def && m.view === 'app' ? def.menu(p, aAct) : null;
  const menu = m.menu?.kind === 'home'
    ? { open: true, spot: m.menu, items: homeItems(m), label: 'Home actions', onTrigger: homeTrigger(m, { msend, openApp }), onClose: act.closeMenu }
    : m.menu
    ? { open: true, spot: m.menu, items: menuItems(m), label: 'Actions', onTrigger: act.trigger, onClose: act.closeMenu }
    : notif.menu && m.view === 'notif'
      ? { open: true, spot: notif.menu, items: noteMenu(notif), label: 'Notification actions', onTrigger: nAct.trigger, onClose: nAct.closeMenu }
      : appMenu?.open
        ? { open: true, spot: p.menu, items: appMenu.items, label: appMenu.label, onTrigger: aAct.trigger, onClose: aAct.closeMenu }
        : { open: false, items: [] };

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

  // What each shortcut does.
  const run = (action) => {
    const open = (patch) => msend({ menu: null, hoverStatus: -1, form: 'minimal', ...patch });
    const v = live.current.m.view;
    if (action === 'launcher') return v === 'launcher' ? open({ view: 'rest', query: '', sel: 0 }) : open({ view: 'launcher', query: '', sel: 0 });
    if (action === 'clipboard') return open({ view: 'launcher', query: '>', sel: 0 });
    if (action === 'hub') return open({ view: v === 'hub' ? 'rest' : 'hub' });
    if (action === 'hubOpen') return open({ view: 'hub' });
    if (action === 'control') return openApp('control', 'direct');
    if (action === 'settings') return openApp('settings', 'direct');
  };

  // Esc closes one layer: a menu, then the open app's innermost layer, the app, the hub or launcher, a notification.
  const escape = (e) => {
    const L = live.current;
    if (L.menuOpen) return;
    const view = L.m.view;
    if (view === 'app' && L.def) {
      if (L.def.layered(L.p, L.aAct)) {
        if (L.def.escape) L.def.escape(L.p, L.aAct, e);
        else L.def.keys(L.p, L.aAct)(e);
      } else L.act.back();
    } else if (view === 'hub') L.act.open('rest');
    else if (view === 'launcher') L.act.launcher.close();
    else if (view === 'notif') L.nAct.escape();
    else return;
    e.preventDefault();
  };

  live.current = { m, act, nAct, def, p, aAct, run, escape, menuOpen: menu.open };

  // Demo: a sample message from the next kind in turn, on the bar's button and once on its own, a few seconds after the desk is on screen and the island is at rest.
  const seen = useSeen(stage);
  const sent = useRef(0);
  const sample = () => msend((cur) => arrivalPatch(cur, demoKinds[sent.current++ % demoKinds.length]));
  useEffect(() => {
    if (!demo || sent.current > 0 || !seen || m.view !== 'rest') return undefined;
    const t = setTimeout(() => {
      if (sent.current === 0 && live.current.m.view === 'rest') sample();
    }, 4500);
    return () => clearTimeout(t);
  }, [demo, seen, m.view]); // eslint-disable-line react-hooks/exhaustive-deps

  useEffect(() => {
    let clean = false;
    let single = 0;
    const down = (e) => {
      if (e.key === 'Meta') {
        clean = !e.repeat || clean;
        return;
      }
      if (e.metaKey) clean = false;
      const action = shortcutOf(e);
      if (!action || live.current.menuOpen) return;
      e.preventDefault();
      e.stopPropagation();
      live.current.run(action);
    };
    const up = (e) => {
      if (e.key !== 'Meta' || !clean) return;
      clean = false;
      // A single tap waits out the double-tap window, so a double tap opens
      // the hub without flashing the launcher first.
      if (single) {
        clearTimeout(single);
        single = 0;
        live.current.run('hubOpen');
        return;
      }
      single = setTimeout(() => {
        single = 0;
        live.current.run('launcher');
      }, 350);
    };
    const esc = (e) => {
      if (e.key === 'Escape' && !e.defaultPrevented) live.current.escape(e);
    };
    window.addEventListener('keydown', down, true);
    window.addEventListener('keyup', up, true);
    window.addEventListener('keydown', esc);
    return () => {
      clearTimeout(single);
      window.removeEventListener('keydown', down, true);
      window.removeEventListener('keyup', up, true);
      window.removeEventListener('keydown', esc);
    };
  }, []);

  // An app takes the keyboard when it opens, so its own keys reach it.
  useEffect(() => {
    if (m.view === 'app' && !stage.current?.contains(document.activeElement)) stage.current?.focus({ preventScroll: true });
  }, [m.view, m.app]);

  // The launcher's field takes the caret once its section has mounted.
  useEffect(() => {
    if (m.view !== 'launcher') return undefined;
    let frame = 0;
    let tries = 0;
    const seek = () => {
      const field = stage.current?.querySelector('input');
      if (field && document.activeElement !== field) field.focus({ preventScroll: true });
      if (tries++ < 60) frame = requestAnimationFrame(seek);
    };
    seek();
    return () => cancelAnimationFrame(frame);
  }, [m.view]);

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
      <div ref={stage} tabIndex={-1} onPointerDown={outside} onKeyDown={stageKeys} style={{ position: 'absolute', inset: 0, outline: 'none' }}>
        <StackPeek count={notif.stack?.length ?? 0} body={body} shown={m.view === 'notif' ? peek : 0} />
        <Island body={body} label={`Isla, ${m.view === 'rest' ? 'at rest' : m.view}`} bodyProps={pillProps}>
          <RestLayer history={tl} time={time} state={m} act={act} />
          {on('hub') ? <HubSheet history={tl} time={time} state={{ ...m, flying: fly > 0.002 }} width={w} act={act} /> : null}
          {on('app') && def ? <def.Surface history={projectHistory(tl, appId)} time={time} state={p} act={aAct} body={body} /> : null}
          {on('launcher') ? <Launcher history={tl} time={time} state={m} width={w} act={act.launcher} autoFocus /> : null}
          <Layer k={nk('glance', 80)} body={body} inert={m.view !== 'notif' || notif.view !== 'glance'}>
            <div style={{ position: 'absolute', inset: 0, opacity: fresh, transform: `translateY(${(1 - fresh) * -10}px)` }}>{notif.note ? <NoteGlance state={notif} time={time} on={nAct.glance} /> : null}</div>
          </Layer>
          <Layer k={nk('banner')} width={notifSpec.banner.w} body={body} inert={m.view !== 'notif' || notif.view !== 'banner'}>
            {notif.note ? <Banner state={notif} time={time} on={nAct.banner} /> : null}
          </Layer>
          <Flier state={{ ...m, apps }} p={fly} width={w} settle to={{ x: 18 - w / 2, y: 12, size: 28 }} />
        </Island>
        {backK > 0.001 ? (
          <div style={{ position: 'absolute', top: backSpec.top, left: `calc(50% - ${w / 2 + backSpec.size + backSpec.gap + 9}px)`, zIndex: 3, opacity: backK, transform: `translateX(${(1 - backK) * 10}px)`, pointerEvents: m.view === 'app' ? 'auto' : 'none' }}>
            <CircleButton glyph={glyphs.chevronLeft} label="Back to the hub" size={backSpec.size} onPress={act.back} />
          </div>
        ) : null}
        <ToastHost pick={toastPick} time={time} top={body.h + 14} />
        <ContextMenu open={menu.open} x={menu.spot?.x} y={menu.spot?.y} bounds={menu.spot?.bounds} items={menu.items} label={menu.label} onTrigger={menu.onTrigger} onClose={menu.onClose} />
      </div>
      {demo ? (
        <DemoHints view={m.view} focused={focused} onNotify={sample} onReset={() => msend(() => initialState(variant))} />
      ) : (
        <DevPanel
          variant={variant}
          onNotify={(id) => msend((cur) => arrivalPatch(cur, id))}
          onReset={() => msend(() => initialState(variant))}
          onTheme={() => msend((cur) => ({ sub: { ...cur.sub, settings: { ...cur.sub.settings, ...schemePatch(cur, variant === 'dark' ? 'light' : 'dark') } } }))}
        />
      )}
    </>
  );
}

// `demo` is the visitor's desk (wallpaper, hint bar, a theme the page can set); without it, the story's own developer panel.
export function Playground({ demo = false }) {
  const outer = useIslaTheme();
  const script = useMemo(() => [{ at: 0, state: initialState(outer.variant) }], []); // eslint-disable-line react-hooks/exhaustive-deps
  const { history, time, send } = useHistory(script);
  const tl = useMemo(() => timelineOf(history), [history]);
  const m = stateAt(tl, time);
  const variant = themeOf(m);
  const host = useDemoHost({ enabled: demo, onTheme: (v) => send((cur) => ({ sub: { ...cur.sub, settings: { ...cur.sub.settings, ...schemePatch(cur, v) } } })) });

  // The Storybook toolbar's theme still works: a change there flips the island's own switch.
  const seen = useRef(outer.variant);
  useEffect(() => {
    if (seen.current === outer.variant) return;
    seen.current = outer.variant;
    send((cur) => ({ sub: { ...cur.sub, settings: { ...cur.sub.settings, ...schemePatch(cur, outer.variant) } } }));
  }, [outer.variant, send]);

  // Real time by default: the clock keeps running past any scripted end.
  useEffect(() => {
    if (!clock.get().playing && clock.get().time === 0) clock.play();
  }, []);

  return (
    <div style={{ position: 'absolute', inset: 0, display: 'flex', flexDirection: 'column' }}>
      <IslaTheme variant={variant}>
        {demo ? <Wallpaper variant={variant} /> : null}
        <Stage tl={tl} time={time} m={m} send={send} variant={variant} demo={demo} focused={host.focused} />
      </IslaTheme>
    </div>
  );
}
