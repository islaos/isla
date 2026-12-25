// Settings and the Control center: one state, two faces, plus the pairing card.
import { glyphs } from '../../kit/core/glyphs.js';
import { SettingsApp, settingsSize } from '../../settings/app/SettingsApp.jsx';
import { ControlCard } from '../../settings/control/ControlCard.jsx';
import { cardSize } from '../../settings/control/control-model.js';
import { settingsAct } from '../../settings/data/settings-act.js';
import { settingsBase } from '../../settings/data/settings-state.js';
import { toastAt } from '../../settings/flows/SettingsShell.jsx';
import { menuItems as settingsMenu } from '../../settings/flows/menus.js';
import { PairingCard } from '../../settings/pairing/PairingCard.jsx';
import { pairingHeight, pairingSpec } from '../../settings/pairing/pairing-copy.js';
import { Fade, alive, toHub } from './shared.jsx';

// Settings and the Control center share one state; the master's `app`
// ('settings' or 'control') picks which of its views is open.
export const settings = {
  id: 'settings',
  name: 'Settings',
  glyph: glyphs.settings,
  tone: 2,
  base: (variant = 'dark') => ({
    ...settingsBase,
    view: 'rest',
    prefs: { ...settingsBase.prefs, scheme: variant },
    tiles: { ...settingsBase.tiles, dark: variant === 'dark' },
  }),
  view: (sub, open) => ({ view: open ? (sub.view === 'rest' ? 'settings' : sub.view) : 'rest' }),
  opened: (sub, id, page) =>
    id === 'control'
      ? { ...sub, view: 'control', cpage: 'front', menu: null }
      : { ...sub, view: 'settings', page: page ?? sub.page, menu: null },
  closes: (patch) => (patch.view === 'rest' ? toHub : {}),
  size: (p) =>
    p.view === 'control'
      ? cardSize(p)
      : p.view === 'pairing'
        ? { activity: 'app', w: pairingSpec.width, h: pairingHeight(p.pairing?.kind), r: pairingSpec.radius }
        : settingsSize(),
  act: (p, send, stage) => {
    const base = settingsAct(p, send, stage);
    // Dark and Light are one switch with two faces: the Appearance page's scheme and the Control center's Dark tile.
    return {
      ...base,
      hosted: true,
      pref: (key, value) =>
        key === 'scheme'
          ? send((cur) => ({
              prefs: { ...cur.prefs, scheme: value },
              tiles: { ...cur.tiles, dark: value === 'auto' ? cur.tiles.dark : value === 'dark' },
            }))
          : base.pref(key, value),
      tile: (key) =>
        key === 'dark'
          ? send((cur) => ({
              tiles: { ...cur.tiles, dark: !cur.tiles.dark },
              prefs: { ...cur.prefs, scheme: cur.tiles.dark ? 'light' : 'dark' },
            }))
          : base.tile(key),
    };
  },
  keys: () => () => {},
  layered: (p) => p.view === 'pairing' || (p.view === 'control' && p.cpage !== 'front'),
  escape: (p, act) => (p.view === 'pairing' ? act.decline() : act.cpage('front')),
  menu: (p, act) => ({ open: Boolean(p.menu), items: settingsMenu(p, act), label: 'Actions' }),
  toast: (p, time) => toastAt(p, time ?? 0),
  Surface: ({ history, time, state: st, act, body }) => (
    <>
      {alive(history, time, 'settings') ? (
        <Fade history={history} time={time} view="settings">
          <SettingsApp history={history} time={time} state={st} act={act} width={body.w} />
        </Fade>
      ) : null}
      {alive(history, time, 'control') ? (
        <Fade history={history} time={time} view="control">
          <ControlCard history={history} time={time} state={st} act={act} width={body.w} />
        </Fade>
      ) : null}
      {alive(history, time, 'pairing') && st.pairing ? (
        <Fade history={history} time={time} view="pairing">
          <div
            style={{
              position: 'absolute',
              top: 0,
              bottom: 0,
              left: (body.w - pairingSpec.width) / 2,
              width: pairingSpec.width,
            }}
          >
            <PairingCard pairing={st.pairing} time={time} act={act} />
          </div>
        </Fade>
      ) : null}
    </>
  ),
};
