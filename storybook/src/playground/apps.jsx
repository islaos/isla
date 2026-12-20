// The playground's app registry: for each island app, how its own state projects from the master one, how big its body is, its handlers, its Esc layers, its right click menu, its toast and the surface it draws, all reused from the area's own modules.
import { glyphs } from '../kit/core/glyphs.js';
import { changesOf } from '../pill/motion/deck.js';
import { revealAt } from '../pill/motion/tween.js';
import { calendarKeys } from '../calendar/calendar-keys.js';
import { calendarAct } from '../calendar/calendar-act.js';
import { CalendarApp } from '../calendar/app/CalendarApp.jsx';
import { eventMenu } from '../calendar/app/event-menu.js';
import { appBox, calBase, eventsOf } from '../calendar/data/calendar-state.js';
import { monthExtras } from '../calendar/data/events.js';
import { FilesApp } from '../files/browser/FilesApp.jsx';
import { filesBase, filesSizer } from '../files/data/files-state.js';
import { filesAct } from '../files/files-act.js';
import { filesKeys } from '../files/files-keys.js';
import { menuItems as filesMenu } from '../files/FilesStory.jsx';
import { ViewerApp } from '../files/viewer/ViewerApp.jsx';
import { SpotifySurface } from '../media/spotify/SpotifyStage.jsx';
import { spotifyAct } from '../media/spotify/spotify-act.js';
import { menuItems as songMenu } from '../media/spotify/spotify-menu.js';
import { sizeOf as spotifySizeOf, spotifyBase } from '../media/spotify/spotify-model.js';
import { YtSurface } from '../media/ytmusic/YtStage.jsx';
import { ytAct } from '../media/ytmusic/yt-act.js';
import { ytBase, ytSizeOf } from '../media/ytmusic/yt-model.js';
import { DiscordPage } from '../messaging/discord/Discord.jsx';
import { discordBase } from '../messaging/discord/discord-data.js';
import { SlackPage } from '../messaging/slack/Slack.jsx';
import { slackBase } from '../messaging/slack/slack-data.js';
import { TelegramPage } from '../messaging/telegram/Telegram.jsx';
import { tgBase } from '../messaging/telegram/telegram-data.js';
import { WhatsAppPage } from '../messaging/whatsapp/WhatsApp.jsx';
import { waBase } from '../messaging/whatsapp/whatsapp-data.js';
import { chatBase } from '../messaging/parts/chat-model.js';
import { frameSpec, panelBody } from '../messaging/parts/chat-spec.js';
import { PanelPage } from '../messaging/parts/frame/Panel.jsx';
import { chatAct, chatKeys } from '../messaging/parts/frame/chat-act.js';
import { menuItemsOf } from '../messaging/parts/menus.js';
import { SettingsApp, settingsSize } from '../settings/app/SettingsApp.jsx';
import { ControlCard } from '../settings/control/ControlCard.jsx';
import { cardSize } from '../settings/control/control-model.js';
import { settingsAct } from '../settings/data/settings-act.js';
import { settingsBase } from '../settings/data/settings-state.js';
import { toastAt } from '../settings/flows/SettingsShell.jsx';
import { menuItems as settingsMenu } from '../settings/flows/menus.js';
import { PairingCard } from '../settings/pairing/PairingCard.jsx';
import { pairingHeight, pairingSpec } from '../settings/pairing/pairing-copy.js';

// What closing an app does to the master state: back to the hub.
const toHub = { view: 'hub', launchFrom: null, menu: null };

const Fade = ({ history, time, view, children, delay = 120 }) => {
  const p = revealAt(changesOf(history, (s) => s.view === view), time, { delay, inDuration: 200, outDuration: 110 });
  if (p <= 0) return null;
  return <div style={{ position: 'absolute', inset: 0, opacity: p }}>{children}</div>;
};

const alive = (history, time, view) => revealAt(changesOf(history, (s) => s.view === view), time, { inDuration: 1, outDuration: 300 }) > 0;

function chatApp(id, name, glyph, tone, seed, Page, options, extend) {
  return {
    id,
    name,
    glyph,
    tone,
    base: () => ({ ...chatBase, ...seed }),
    view: (_sub, open) => ({ open }),
    closes: (patch) => (patch.open === false ? toHub : {}),
    size: () => ({ activity: 'app', ...panelBody(id), r: frameSpec.radius }),
    act: (p, send, stage) => {
      const base = { ...chatAct(p, send, stage), ...options };
      return { ...base, ...(extend ? extend(base, p) : {}) };
    },
    keys: (p, act) => chatKeys(p, act),
    layered: (p, act) => Boolean(p.switcher || p.replyTo || p.editing || p.thread || p.call || p.watching || (p.chat && act.escCloses)),
    menu: (p) => ({ open: Boolean(p.menu), items: menuItemsOf(p, options), label: p.menu?.kind === 'chat' ? 'Chat actions' : 'Message actions' }),
    toast: (p) => (p.toast ? { ...p.toast, undo: Boolean(p.undo) } : null),
    Surface: ({ history, time, state, act, body }) => (
      <PanelPage app={id} body={body}>
        <Page history={history} time={time} state={state} act={act} />
      </PanelPage>
    ),
  };
}

const callOf = (base) => ({ call: (kind) => base.patch((st, at) => ({ call: { chat: st.chat, kind, at, camera: kind === 'video' } })) });

const chats = [
  chatApp('whatsapp', 'WhatsApp', glyphs.whatsapp, 1, waBase, WhatsAppPage, { escCloses: true, foldable: true }, callOf),
  chatApp('slack', 'Slack', glyphs.slack, 3, slackBase, SlackPage, { thread: true }),
  chatApp('discord', 'Discord', glyphs.discord, 4, discordBase, DiscordPage, {}),
  chatApp('telegram', 'Telegram', glyphs.telegram, 0, tgBase, TelegramPage, { escCloses: true }, callOf),
];

const spotify = {
  id: 'spotify',
  name: 'Spotify',
  glyph: glyphs.spotify,
  tone: 1,
  base: () => ({ ...spotifyBase }),
  view: (sub, open) => ({ view: open ? (sub.view === 'glance' ? 'player' : sub.view) : 'glance' }),
  closes: (patch) => (patch.view === 'glance' ? toHub : {}),
  size: (p) => spotifySizeOf(p),
  act: (p, send, stage) => spotifyAct(p, send, stage),
  keys: () => () => {},
  layered: (p) => p.view !== 'player',
  escape: (_p, act) => act.escape?.(),
  menu: (p) => ({ open: Boolean(p.menu), items: songMenu(p), label: 'Song actions' }),
  toast: (p) => (p.toast ? { ...p.toast, undo: Boolean(p.undo) } : null),
  Surface: ({ history, time, state, act, body }) => <SpotifySurface history={history} time={time} state={state} act={act} body={body} glance={false} />,
};

const ytmusic = {
  id: 'ytmusic',
  name: 'YT Music',
  glyph: glyphs.playlist,
  tone: 2,
  base: () => ({ ...ytBase }),
  view: (_sub, open) => ({ view: open ? 'app' : 'glance' }),
  closes: (patch) => (patch.view === 'glance' ? toHub : {}),
  size: (p) => ytSizeOf(p),
  act: (p, send, stage) => ytAct(p, send, stage),
  keys: () => () => {},
  layered: (p) => p.page === 'player' || Boolean(p.back),
  escape: (_p, act) => act.escape?.(),
  menu: (p) => ({ open: Boolean(p.menu), items: songMenu(p), label: 'Song actions' }),
  toast: (p) => (p.toast ? { ...p.toast, undo: Boolean(p.undo) } : null),
  Surface: ({ history, time, state, act, body }) => <YtSurface history={history} time={time} state={state} act={act} body={body} glance={false} />,
};

const calendar = {
  id: 'calendar',
  name: 'Calendar',
  glyph: glyphs.calendarToday,
  tone: 3,
  base: () => ({ ...calBase }),
  view: (_sub, open) => ({ view: open ? 'app' : 'rest' }),
  closes: (patch) => (patch.view === 'rest' ? toHub : {}),
  size: () => ({ activity: 'app', w: appBox.width, h: appBox.height, r: appBox.radius }),
  act: (p, send, stage) => calendarAct(p, send, stage),
  keys: (p, act) => calendarKeys(p, act),
  layered: (p) => Boolean(p.selected || p.compose || p.search || p.menu),
  menu: (p) => {
    const event = [...eventsOf(p), ...monthExtras].find((e) => e.id === p.menu?.id);
    return { open: Boolean(event), items: event ? eventMenu(event) : [], label: event?.title ?? 'Event' };
  },
  toast: (p) => p.toast ?? null,
  Surface: ({ history, time, state, act, body }) => <CalendarApp history={history} time={time} state={state} width={body.w} act={act} />,
};

const files = {
  id: 'files',
  name: 'Files',
  glyph: glyphs.folder,
  tone: 0,
  base: () => ({ ...filesBase }),
  view: (sub, open) => ({ view: open ? (sub.view === 'viewer' ? 'viewer' : 'files') : 'rest' }),
  closes: (patch) => (patch.view === 'rest' ? toHub : {}),
  size: (p, family) => filesSizer(family)(p),
  act: (p, send, stage) => filesAct(p, send, stage),
  keys: (p, act) => filesKeys(p, act),
  layered: (p) => p.view === 'viewer' || Boolean(p.search) || p.selected.length > 0 || Boolean(p.sheet || p.renaming || p.menu),
  menu: (p) => {
    const items = filesMenu(p);
    return { open: items.length > 0, items, label: items[0]?.header ?? 'Actions' };
  },
  toast: (p) => p.toast ?? null,
  Surface: ({ history, time, state, act, body }) => (
    <>
      {alive(history, time, 'files') ? <FilesApp history={history} time={time} state={state} width={body.w} act={act} /> : null}
      {alive(history, time, 'viewer') ? <ViewerApp history={history} time={time} state={state} body={body} act={act} /> : null}
    </>
  ),
};

// Settings and the Control center share one state; the master's `app`
// ('settings' or 'control') picks which of its views is open.
const settings = {
  id: 'settings',
  name: 'Settings',
  glyph: glyphs.settings,
  tone: 2,
  base: (variant = 'dark') => ({ ...settingsBase, view: 'rest', prefs: { ...settingsBase.prefs, scheme: variant }, tiles: { ...settingsBase.tiles, dark: variant === 'dark' } }),
  view: (sub, open) => ({ view: open ? (sub.view === 'rest' ? 'settings' : sub.view) : 'rest' }),
  opened: (sub, id, page) => (id === 'control' ? { ...sub, view: 'control', cpage: 'front', menu: null } : { ...sub, view: 'settings', page: page ?? sub.page, menu: null }),
  closes: (patch) => (patch.view === 'rest' ? toHub : {}),
  size: (p) => (p.view === 'control' ? cardSize(p) : p.view === 'pairing' ? { activity: 'app', w: pairingSpec.width, h: pairingHeight(p.pairing?.kind), r: pairingSpec.radius } : settingsSize()),
  act: (p, send, stage) => {
    const base = settingsAct(p, send, stage);
    // Dark and Light are one switch with two faces: the Appearance page's scheme and the Control center's Dark tile.
    return {
      ...base,
      hosted: true,
      pref: (key, value) => (key === 'scheme' ? send((cur) => ({ prefs: { ...cur.prefs, scheme: value }, tiles: { ...cur.tiles, dark: value === 'auto' ? cur.tiles.dark : value === 'dark' } })) : base.pref(key, value)),
      tile: (key) => (key === 'dark' ? send((cur) => ({ tiles: { ...cur.tiles, dark: !cur.tiles.dark }, prefs: { ...cur.prefs, scheme: cur.tiles.dark ? 'light' : 'dark' } })) : base.tile(key)),
    };
  },
  keys: () => () => {},
  layered: (p) => p.view === 'pairing' || (p.view === 'control' && p.cpage !== 'front'),
  escape: (p, act) => (p.view === 'pairing' ? act.decline() : act.cpage('front')),
  menu: (p, act) => ({ open: Boolean(p.menu), items: settingsMenu(p, act), label: 'Actions' }),
  toast: (p, time) => toastAt(p, time ?? 0),
  Surface: ({ history, time, state: st, act, body }) => (
    <>
      {alive(history, time, 'settings') ? <Fade history={history} time={time} view="settings"><SettingsApp history={history} time={time} state={st} act={act} width={body.w} /></Fade> : null}
      {alive(history, time, 'control') ? <Fade history={history} time={time} view="control"><ControlCard history={history} time={time} state={st} act={act} width={body.w} /></Fade> : null}
      {alive(history, time, 'pairing') && st.pairing ? (
        <Fade history={history} time={time} view="pairing">
          <div style={{ position: 'absolute', top: 0, bottom: 0, left: (body.w - pairingSpec.width) / 2, width: pairingSpec.width }}>
            <PairingCard pairing={st.pairing} time={time} act={act} />
          </div>
        </Fade>
      ) : null}
    </>
  ),
};

export const registry = Object.fromEntries([...chats, spotify, ytmusic, calendar, files, settings].map((a) => [a.id, a]));

// The nine tiles on the hub, in the order they sit.
const order = ['whatsapp', 'slack', 'discord', 'telegram', 'spotify', 'ytmusic', 'calendar', 'files', 'settings'];
export const hubApps = order.map((id) => {
  const a = registry[id];
  return { id, name: a.name, glyph: a.glyph, tone: a.tone, running: id === 'spotify', badge: id === 'whatsapp' ? 3 : undefined };
});

export const controlApp = { id: 'control', name: 'Control center', glyph: glyphs.settings, tone: 2 };

// What the launcher searches: the nine apps, the Control center, and a few of Settings' pages.
export const catalog = [
  ...hubApps.map((a) => ({ ...a, kind: 'app', detail: 'App, opens in the island', island: true })),
  { ...controlApp, kind: 'app', detail: 'Quick settings, opens in the island', island: true },
  { id: 'sound', name: 'Sound', detail: 'Settings', glyph: glyphs.volumeHigh, tone: 0, kind: 'setting' },
  { id: 'displays', name: 'Displays', detail: 'Settings', glyph: glyphs.monitor, tone: 0, kind: 'setting' },
  { id: 'network', name: 'Network', detail: 'Settings', glyph: glyphs.wifi ?? glyphs.settings, tone: 0, kind: 'setting' },
  { id: 'appearance', name: 'Appearance', detail: 'Settings, light and dark', glyph: glyphs.settings, tone: 0, kind: 'setting' },
  { id: 'keyboard', name: 'Keyboard', detail: 'Settings', glyph: glyphs.keyboard, tone: 0, kind: 'setting' },
];
