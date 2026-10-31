// Isla's real keys on the desk: the binds of modules/hyprland.conf, with Alt standing in for Super (browsers keep Super), Alt+Q for Alt+Tab, and a tap of Super or Alt for the launcher.
(function () {
  'use strict';

  const X = window.IslaExplorer;
  const F = window.IslaFeatures;

  // What a bind does on the desk. `S` is Super, `SA` Super+Alt, `SS`
  // Super+Shift; the key is KeyboardEvent.code, so any layout works.
  const app = (id) => () => X.apps.toggle(id);
  const surf = (id) => () => (X.isOpen(id) && X.current.handle && X.current.handle.again ? X.current.handle.again() : X.toggle(id));
  const reach = (id) => () => X.reach(id);
  const glance = (fn) => () => fn(X.pill.deck);
  const BINDS = {
    S: {
      KeyE: app('files'), KeyS: app('spotify'), KeyW: app('whatsapp'), KeyA: app('slack'), KeyG: app('discord'), KeyT: app('telegram'),
      KeyC: surf('control'), KeyM: surf('system'), KeyN: surf('notes'), KeyL: surf('lock'), KeyV: surf('clipboard'), Backquote: surf('overview'),
      KeyI: () => X.pill.togglePanel(), Slash: () => X.map.toggle(), Backslash: () => X.map.toggle(),
    },
    SS: {
      KeyC: app('calendar'), KeyM: app('mail'), Comma: app('settings'), KeyS: surf('capture'), KeyR: surf('record-region'), KeyD: surf('annotate'),
      KeyP: surf('color'), KeyX: surf('text'), KeyW: surf('wallpaper'), KeyN: () => X.notify.clear(), KeyO: surf('monitors-off'),
      KeyT: () => X.set('dark', !X.state.dark),
    },
    SA: {
      KeyJ: () => X.meeting.join(), KeyR: surf('record-monitor'), KeyW: reach('wallhaven'), KeyP: () => X.demoMode.toggle(), KeyB: glance((d) => (X.pill.show('timer'), d.popOut())),
      BracketLeft: glance((d) => (X.pill.closeAll(), d.step(-1))), BracketRight: glance((d) => d.next()), ArrowDown: glance((d) => d.activate()),
      ArrowUp: glance((d) => d.closeAll()), Home: glance((d) => d.home()), Equal: () => X.size.step(1), Minus: () => X.size.step(-1), Digit0: () => X.size.reset(),
    },
  };
  for (let n = 1; n <= 9; n++) BINDS.SA['Digit' + n] = glance((d) => d.pager.pages[n - 1] && (X.pill.closeAll(), d.pager.jump(n - 1)));

  const PLAIN = {
    PrintScreen: (e) => X.open(e.shiftKey ? 'shot-monitor' : e.altKey ? 'shot-window' : 'capture'),
    AudioVolumeUp: () => (X.osd ? X.osd(1) : X.open('media-keys')),
    AudioVolumeDown: () => (X.osd ? X.osd(-1) : X.open('media-keys')),
    MediaPlayPause: () => X.music.toggle(),
    MediaTrackNext: () => X.music.next(),
    MediaTrackPrevious: () => X.music.previous(),
  };

  // Which table a key event reads: the real Super, or Alt standing in.
  function table(e) {
    if (e.metaKey) return e.altKey ? 'SA' : e.shiftKey ? 'SS' : e.ctrlKey ? null : 'S';
    if (e.altKey && e.ctrlKey) return e.shiftKey ? null : 'SA';
    if (e.altKey) return e.shiftKey ? 'SS' : 'S';
    return null;
  }

  // The switcher: Alt+Tab when the browser lets it through, else Alt+Q;
  // letting go of Alt switches.
  function switcher(e) {
    const hit = (e.code === 'Tab' || e.code === 'KeyQ') && e.altKey && !e.ctrlKey && !e.metaKey;
    if (!hit) return false;
    if (X.isOpen('switcher') && X.current.handle) X.current.handle.next(e.shiftKey);
    else X.open('switcher', { back: e.shiftKey });
    return true;
  }

  let tap = null;
  let lastTap = 0;
  function onDown(e) {
    tap = (e.key === 'Meta' || e.key === 'Alt') && !e.repeat ? e.key : null;
    const plain = e.ctrlKey && e.altKey && e.code === 'Backspace' ? () => X.open('emergency') : !e.metaKey && PLAIN[e.code];
    if (plain) {
      plain(e);
      return true;
    }
    if (switcher(e)) return true;
    const t = table(e);
    const fn = t && BINDS[t][e.code];
    if (!fn) return false;
    fn();
    return true;
  }
  // A lone tap of Super (or Alt) opens the launcher; two quick taps the panel.
  function onUp(e) {
    if (e.key === 'Alt' && X.isOpen('switcher') && X.current.handle) {
      X.current.handle.commit();
      return true;
    }
    if (!tap || e.key !== tap) return false;
    tap = null;
    const now = performance.now();
    if (now - lastTap < 350) {
      lastTap = 0;
      X.pill.togglePanel();
    } else {
      lastTap = now;
      X.toggle('launcher');
    }
    return true;
  }

  // Key names as the shell's binds write them, and the stand-in here.
  const NAMES = { comma: ',', grave: '`', 'code:61': '/', 'code:97': '/', bracketleft: '[', bracketright: ']', equal: '=', minus: '-', Super_L: '', BackSpace: 'Backspace' };
  const MODS = { SUPER: 'Alt', 'SUPER ALT': 'Ctrl+Alt', 'SUPER SHIFT': 'Alt+Shift', ALT: 'Alt', SHIFT: 'Shift', 'ALT SHIFT': 'Alt+Shift', 'CTRL ALT': 'Ctrl+Alt' };
  function here(feature) {
    const bind = feature && feature.keys[0];
    if (!bind || feature.hint) return '';
    const [mods, key] = bind.split(',').map((s) => s.trim());
    if (key === 'Super_L') return 'tap Alt';
    if (mods === 'ALT' && key === 'Tab') return 'Alt+Q';
    if (!mods.includes('SUPER')) return '';
    const name = NAMES[key] !== undefined ? NAMES[key] : key.length === 1 ? key.toUpperCase() : key;
    return MODS[mods] + '+' + name;
  }

  X.keys = {
    onDown,
    onUp,
    here,
    // "Super+W" from a manifest's keys.
    text: (keys) => (keys && keys.length ? keys.join('+') : ''),
    standIn: () => ({ next: 'Alt+Q', prev: 'Alt+Shift+Q', commit: 'Let go of Alt to switch.' }),
    glyphOf: (id) => ({ files: 'folder', viewer: 'f_image', settings: 'cog', calendar: 'calendar_today', mail: 'message' })[id] || id,
    caps: (feature) => F.keycaps(feature),
  };
})();
