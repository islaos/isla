// What the desk's invented windows show: Ghostty with a prompt that answers a few commands, Chrome with tabs, VS Code with a file, Obsidian with notes.
(function () {
  'use strict';

  const { h } = window.Isla;
  const X = window.IslaExplorer;

  const PROMPT = 'alex@islabox ~/tidepool $ ';
  // The commands the fake prompt knows; anything else is not found.
  const ANSWERS = {
    help: 'Try: ls, git status, nix build, date, clear',
    ls: 'Cargo.toml  README.md  flake.nix  src  tests',
    'git status': 'On branch main\nChanges not staged for commit:\n  modified:   src/tide.rs',
    'nix build': "building '/nix/store/7x1k...-tidepool-0.4.2.drv'...\nresult -> /nix/store/qa2m...-tidepool-0.4.2",
    date: () => new Date().toString().slice(0, 24),
    whoami: 'alex',
  };

  function ghostty() {
    const out = h('div', 'ex-term-out', [h('div', null, 'Welcome to fish. Type help for a few commands this window knows.')]);
    const input = h('input', 'ex-term-in');
    Object.assign(input, { type: 'text', autocomplete: 'off', spellcheck: false });
    input.setAttribute('aria-label', 'Ghostty prompt');
    const line = h('label', 'ex-term-line', [h('span', 'ex-term-ps', PROMPT), input]);
    const el = h('div', 'ex-wb ex-term', [out, line]);
    const run = (cmd) => {
      const c = cmd.trim();
      if (c === 'clear') return out.replaceChildren();
      const a = ANSWERS[c];
      const text = typeof a === 'function' ? a() : a || (c ? `fish: Unknown command: ${c.split(' ')[0]}` : '');
      out.append(h('div', null, PROMPT + cmd), ...(text ? [h('div', 'ex-term-res', text)] : []));
      el.scrollTop = el.scrollHeight;
    };
    input.addEventListener('keydown', (e) => {
      if (e.key !== 'Enter') return;
      e.preventDefault();
      run(input.value);
      input.value = '';
    });
    el.addEventListener('click', () => input.focus({ preventScroll: true }));
    // The launcher pastes here: the text lands in the prompt.
    const paste = (text) => {
      input.value += text;
    };
    return { el, paste, title: h('span', 'ex-wtitle', '~/tidepool') };
  }

  const PAGES = {
    notes: ['tidepool.example/releases', 'Tidepool 0.4.2', ['Faster tide tables on cold start.', 'Offline maps for the Lumeira coast.', 'Fixed: the moon phase was a day early in leap years.']],
    ferry: ['lumeira-ferries.example', 'Ferries from Lumeira', ['07:40 to Ilha Clara, platform 2', '09:15 to Porto Seco, platform 1', '12:30 to Ilha Clara, platform 2']],
    meet: ['meet.google.com/kfr-tqzp-wnx', 'Design review', ['You joined the call. 4 people are here.', 'Camera on, microphone on.']],
  };

  function chrome() {
    const tabs = h('span', 'ex-tabs');
    const url = h('span', 'ex-url');
    const page = h('div', 'ex-page');
    const el = h('div', 'ex-wb ex-chrome', [h('div', 'ex-bar', [tabs, url]), page]);
    const go = (id) => {
      const [u, title, lines] = PAGES[id];
      url.textContent = u;
      page.replaceChildren(h('h3', null, title), ...lines.map((l) => h('p', null, l)));
      Array.from(tabs.children).forEach((t) => t.setAttribute('aria-selected', String(t.dataset.page === id)));
    };
    const tab = (id) => {
      const t = h('button', 'ex-tab', PAGES[id][1]);
      t.type = 'button';
      t.dataset.page = id;
      t.addEventListener('click', () => go(id));
      return t;
    };
    tabs.append(tab('notes'), tab('ferry'));
    go('notes');
    // Join the meeting opens Meet in a new tab.
    const meet = () => {
      if (!tabs.querySelector('[data-page="meet"]')) tabs.append(tab('meet'));
      go('meet');
    };
    return { el, go, meet };
  }

  // Each line: [kind, text] runs; k keyword, f function, s a type.
  const CODE = [
    [['k', 'use '], ['', 'crate::table::{Kind, Table, Tide, Time};']],
    [],
    [['', '/// The next high tide after `now`, if the table has one.']],
    [['k', 'pub fn '], ['f', 'next_high'], ['', '(table: &'], ['s', 'Table'], ['', ', now: '], ['s', 'Time'], ['', ') -> Option<'], ['s', 'Tide'], ['', '> {']],
    [['', '    table']],
    [['', '        .iter()']],
    [['', '        .filter(|t| t.at > now && t.kind == '], ['s', 'Kind::High'], ['', ')']],
    [['', '        .min_by_key(|t| t.at)']],
    [['', '        .copied()']],
    [['', '}']],
  ];
  function vscode() {
    const files = ['Cargo.toml', 'flake.nix', 'src/main.rs', 'src/tide.rs', 'tests/tables.rs'].map((f) => h('span', f === 'src/tide.rs' ? 'is-on' : '', f));
    const line = (runs, i) => h('div', 'ex-code-line', [h('i', null, String(i + 1)), ...runs.map(([k, t]) => h('span', k ? 'ex-c-' + k : null, t))]);
    const code = h('div', 'ex-code', CODE.map(line));
    return { el: h('div', 'ex-wb ex-vscode', [h('div', 'ex-tree', files), code]), title: h('span', 'ex-wtitle', 'tide.rs') };
  }

  const NOTES = {
    'Ferry days': ['Leave by 07:20 for the 07:40 boat.', 'Bring the tide table, the cafe at the pier closes at noon.'],
    'Kitchen ideas': ['Open shelves on the left wall.', 'Ask Inês about the tiles from the market.'],
    'Reading list': ['The Salt Road, chapters 4 to 7.', 'A field guide to coastal birds.'],
  };
  function obsidian() {
    const note = h('div', 'ex-note-page');
    const list = h('div', 'ex-tree');
    const open = (name) => {
      note.replaceChildren(h('h3', null, name), ...NOTES[name].map((l) => h('p', null, l)));
      Array.from(list.children).forEach((b) => b.classList.toggle('is-on', b.textContent === name));
    };
    Object.keys(NOTES).forEach((name) => {
      const b = h('button', null, name);
      b.type = 'button';
      b.addEventListener('click', () => open(name));
      list.append(b);
    });
    open('Ferry days');
    return { el: h('div', 'ex-wb ex-obsidian', [list, note]) };
  }

  X.winApps = { ghostty, chrome, vscode, obsidian };
})();
