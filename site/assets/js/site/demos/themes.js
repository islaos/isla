// The themes demo: Appearance, a theme per mode, a live theme file and the sizes, on an island showing the panel, its settings or a notification.
(function () {
  'use strict';

  const S = window.IslaSite;
  const { $, now, today, SAMPLE, TRACKS, Themes, themeFile, scaleText } = S;
  const { radios } = S.themeControls;
  const { Island, h } = window.Isla;

  const stage = $('#themes-stage');
  const host = $('#isla-themes');
  const caption = $('#themes-controls');
  const system = window.matchMedia('(prefers-color-scheme: dark)');
  const state = { view: 'panel', appearance: 'auto', darkTheme: 'dark', lightTheme: 'light', palette: 'heather', ui: 1, text: 1, notice: 1 };
  let file = themeFile(Themes.DUSK);
  let inline = [];

  const mode = () => (state.appearance === 'auto' ? (system.matches ? 'dark' : 'light') : state.appearance);
  const lists = () => ({ dark: Themes.themesFor('dark', state.palette, file), light: Themes.themesFor('light', state.palette, file) });
  const pick = (all, m) => all[m].find((t) => t.id === state[m + 'Theme']) || all[m][0];

  // The island, fit to the stage with room for the 125% interface size;
  // the sizes multiply that fit, notifications by their own factor too,
  // up to what the screen's width holds.
  const island = new Island(host, { scale: 1 });
  S.islands.push(island);
  let fitted = 1;
  function scaleFor(name) {
    const room = (stage.clientWidth - 16) / (island.views[name].width + 18);
    return Math.min(room, fitted * state.ui * (name === 'notification' ? state.notice : 1));
  }
  function fit() {
    fitted = Math.max(0.4, Math.min(1, (stage.clientWidth - 16) / (420 * 1.25 + 18)));
    stage.style.setProperty('--m', fitted.toFixed(3));
    island.setScale(scaleFor(island.current));
    island.settle();
  }
  S.stages.push(fit);

  const message = SAMPLE.messages[0];
  const HISTORY = SAMPLE.messages.map((m, i) => ({ app: m.app, summary: m.from, body: m.text, time: ['14:02', '13:40', '12:15'][i] }));
  const panelData = () =>
    Object.assign({}, SAMPLE, {
      view: 'expanded',
      time: now(),
      date: today(),
      temp: SAMPLE.weather.temp,
      weatherIcon: SAMPLE.weather.icon,
      track: TRACKS.happen,
      history: HISTORY,
    });
  const NOTE = { notification: { app: message.app, summary: message.from, body: message.text, when: 'now', actions: ['Reply', 'Mark as read'] } };

  // (Re)builds a state at the text size, keeping the settings' scroll.
  function define(name, data) {
    const old = island.views[name];
    const top = old && old.scroller ? old.scroller.scrollTop : 0;
    const view = island.define(name, data);
    scaleText(view.el, state.text);
    if (view.scroller) view.scroller.scrollTop = top;
    island.refit(name);
    return view;
  }

  // The settings card mirrors the controls; `group` scrolls it into view.
  function mirror(all, group) {
    const data = { view: 'island_settings', appearance: state.appearance, light: all.light, dark: all.dark };
    Object.assign(data, { lightTheme: pick(all, 'light').id, darkTheme: pick(all, 'dark').id, ui: state.ui, text: state.text, notice: state.notice });
    const view = define('settings', data);
    if (group && island.current === 'settings') view.scrollTo(group);
  }

  // Puts the theme on the island's host: its class (and palette), or a
  // theme file's derived tokens inline. The tokens crossfade (themes.css).
  function paint(theme, m) {
    host.className = 'stage-isla isla-themed' + (theme.cls ? ' ' + theme.cls : '');
    if (theme.data) Object.assign(host.dataset, theme.data);
    else ['palette', 'mode'].forEach((k) => delete host.dataset[k]);
    inline.forEach((k) => host.style.removeProperty(k));
    inline = Object.keys(theme.props || {});
    inline.forEach((k) => host.style.setProperty(k, theme.props[k]));
    stage.dataset.mode = m;
  }

  // legible(): the accent as shown beside the one asked for, and why.
  function readoutText(t, m) {
    const head = `${t.name}: accent ${t.accent} on its sheet ${t.sheet}, ${Themes.ratio(t.accent, t.sheet)}.`;
    if (t.asked === t.accent) return `${head} ${t.asked} holds 4.5:1 on every surface as given, so it is used as is.`;
    const move = m === 'dark' ? 'lightens' : 'darkens';
    return `${head} The theme asks for ${t.asked}; Isla ${move} it, hue kept, until it holds 4.5:1 on every surface.`;
  }

  const chipsOf = (list) => list.map((t) => ({ value: t.id, label: t.name, swatch: t.swatch }));
  const paletteChips = (m) =>
    Object.keys(Themes.PALETTES).map((id) => ({ value: id, label: Themes.PALETTES[id].name, swatch: Themes.themesFor(m, id, null)[1].swatch }));

  const ctl = {};
  const readout = h('p', 'th-readout');
  readout.setAttribute('aria-live', 'polite');

  function render(group) {
    const all = lists();
    const m = mode();
    const theme = pick(all, m);
    paint(theme, m);
    ctl.appearance.set(state.appearance);
    ctl.appearance.hint.textContent = `Automatic follows the system (Super+Shift+T). Your system is ${system.matches ? 'dark' : 'light'} right now.`;
    ctl.dark.setOptions(chipsOf(all.dark), pick(all, 'dark').id);
    ctl.light.setOptions(chipsOf(all.light), pick(all, 'light').id);
    ctl.palette.setOptions(paletteChips(m), state.palette);
    readout.textContent = readoutText(theme, m);
    mirror(all, group);
  }

  function showView(name) {
    state.view = name;
    ctl.view.set(name);
    island.show(name);
    island.setScale(scaleFor(name));
  }

  // Interface size scales the island, Text size the type in every state,
  // Notifications the notification (shown when it is picked).
  function setSize(key, value) {
    state[key] = value;
    ctl[key].set(value);
    if (key === 'text') ['panel', 'notification'].forEach((name) => define(name, name === 'panel' ? panelData() : NOTE));
    if (key === 'notice' && state.view !== 'notification') showView('notification');
    island.setScale(scaleFor(island.current));
    mirror(lists(), 'size');
  }

  // A valid edit of the theme file applies at once and picks it in its
  // variant's list, as saving the file in use does.
  function onFile(next) {
    file = next;
    state[next.variant + 'Theme'] = 'file';
    render('appearance');
  }

  const percent = (values) => values.map((v) => ({ value: v, label: Math.round(v * 100) + '%' }));

  function buildControls() {
    ctl.view = radios('Show', 'seg', showView);
    ctl.appearance = radios('Appearance', 'seg', (v) => ((state.appearance = v), render('appearance')), ' ');
    ctl.dark = radios('Dark theme', 'chips', (v) => ((state.darkTheme = v), render('appearance')));
    ctl.light = radios('Light theme', 'chips', (v) => ((state.lightTheme = v), render('appearance')));
    ctl.palette = radios('Noctalia palette', 'chips', (v) => {
      state.palette = v;
      state[mode() + 'Theme'] = 'noctalia';
      render('appearance');
    });
    ctl.ui = radios('Interface size', 'seg', (v) => setSize('ui', v));
    ctl.text = radios('Text size', 'seg', (v) => setSize('text', v));
    ctl.notice = radios('Notifications', 'seg', (v) => setSize('notice', v));
    ctl.view.setOptions([{ value: 'panel', label: 'Panel' }, { value: 'settings', label: 'Island settings' }, { value: 'notification', label: 'Notification' }], state.view);
    ctl.appearance.setOptions([{ value: 'auto', label: 'Automatic' }, { value: 'light', label: 'Light' }, { value: 'dark', label: 'Dark' }], state.appearance);
    ctl.ui.setOptions(percent([0.9, 1, 1.1, 1.25, 1.5]), state.ui);
    ctl.text.setOptions(percent([0.9, 1, 1.15, 1.3, 1.5]), state.text);
    ctl.notice.setOptions([{ value: 1, label: 'Normal' }, { value: 1.2, label: 'Large' }, { value: 1.4, label: 'Larger' }], state.notice);
    const themes = h('div', 'th-col', [ctl.view.el, ctl.appearance.el, ctl.dark.el, ctl.light.el, ctl.palette.el, readout]);
    const sizes = h('div', 'th-sizes', [ctl.ui.el, ctl.text.el, ctl.notice.el]);
    caption.append(themes, S.themeFileEditor({ onFile, mode, last: () => file.name }), sizes);
  }

  buildControls();
  define('panel', panelData());
  define('notification', NOTE);
  render();
  island.show('panel');
  fit();
  system.addEventListener('change', () => render('appearance'));
})();
