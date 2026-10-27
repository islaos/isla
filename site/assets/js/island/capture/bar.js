// Capture's bar (Print, Super+Shift+S) and the live recording row it leaves on the pill.
(function () {
  'use strict';

  const { Views, h, glyph, rv } = window.Isla;

  // CaptureBar.qml: 52 high, Screenshot or Record, the targets, then the
  // screen tools (screenshots) or the audio and Record, Options and Close.
  const TARGETS = {
    screenshot: [
      ['area', 'selection_drag', 'Area (Super+Shift+S)'],
      ['window', 'window', 'Window (Alt+Print)'],
      ['monitor', 'monitor', 'Monitor (Shift+Print)'],
    ],
    record: [
      ['region', 'selection_drag', 'Region (Super+Shift+R)'],
      ['monitor', 'monitor', 'Monitor (Super+Alt+R)'],
    ],
  };
  const TOOLS = [
    ['annotate', 'pen', 'Annotate the screen (Super+Shift+D)'],
    ['color', 'eyedropper', 'Pick a color (Super+Shift+C)'],
    ['text', 'text_recognition', 'Text from a region (Super+Shift+X)'],
  ];

  function tool(icon, label, onClick) {
    const b = h('button', 'i-cap-tool', glyph(icon));
    b.type = 'button';
    b.title = label;
    b.setAttribute('aria-label', label);
    b.addEventListener('click', onClick);
    return b;
  }
  function pill(cls, icon, text, trailing) {
    const b = h('button', 'i-cap-pill ' + cls, [icon && glyph(icon), h('b', null, text), trailing && glyph(trailing)]);
    b.type = 'button';
    return b;
  }

  // `d.on(kind, value)` hears every press: mode, target, tool, audio,
  // options, record, close. `setMode` and `setTarget` move the bar.
  Views.capture = (d) => {
    const on = (kind, value) => d.on && d.on(kind, value);
    const modes = h('div', 'i-cap-seg', [
      pill('', 'screenshots', 'Screenshot'),
      pill('', 'record_circle', 'Record'),
    ]);
    const [shotBtn, recBtn] = modes.children;
    modes.setAttribute('role', 'group');
    modes.setAttribute('aria-label', 'Capture');
    shotBtn.addEventListener('click', () => on('mode', 'screenshot'));
    recBtn.addEventListener('click', () => on('mode', 'record'));
    const targets = {};
    const targetRow = (mode) =>
      h(
        'span',
        'i-cap-set',
        TARGETS[mode].map(([id, icon, label]) => (targets[mode + id] = tool(icon, label, () => on('target', id))))
      );
    const shotTargets = targetRow('screenshot');
    const recTargets = targetRow('record');
    const tools = h('span', 'i-cap-set', TOOLS.map(([id, icon, label]) => tool(icon, label, () => on('tool', id))));
    const audio = pill('i-cap-audio', 'volume_high', 'System audio', 'chevron_down');
    audio.addEventListener('click', () => on('audio'));
    const options = pill('', null, 'Options', 'chevron_down');
    options.addEventListener('click', () => on('options'));
    const record = pill('i-cap-record', 'record_circle', 'Record');
    record.addEventListener('click', () => on('record'));
    const close = tool('close', 'Close', () => on('close'));
    const sep = () => h('span', 'i-cap-sep');
    const bar = rv(
      h('div', 'i-cap', [modes, sep(), shotTargets, recTargets, sep(), tools, audio, sep(), options, record, close]),
      60,
      '0.96'
    );
    bar.setAttribute('role', 'toolbar');
    bar.setAttribute('aria-label', 'Capture');
    const view = {
      el: h('div', 'i-view-inner', bar),
      w: 'fit',
      pad: 0,
      h: 52,
      radius: 26,
      onResize: null,
      mode: 'screenshot',
      setMode(mode) {
        view.mode = mode;
        const shots = mode === 'screenshot';
        shotBtn.classList.toggle('is-on', shots);
        recBtn.classList.toggle('is-on', !shots);
        shotBtn.setAttribute('aria-pressed', shots ? 'true' : 'false');
        recBtn.setAttribute('aria-pressed', shots ? 'false' : 'true');
        shotTargets.hidden = tools.hidden = !shots;
        recTargets.hidden = audio.hidden = record.hidden = shots;
        if (view.onResize) view.onResize();
      },
      setTarget(id) {
        for (const [key, b] of Object.entries(targets)) {
          const hit = key === view.mode + id;
          b.classList.toggle('is-on', hit);
          b.setAttribute('aria-pressed', hit ? 'true' : 'false');
        }
      },
    };
    view.setMode(d.mode || 'screenshot');
    view.setTarget(d.target || 'area');
    return view;
  };

  // RecorderRow.qml: the dot, the elapsed time in a fixed box, where and
  // with what sound, and Stop.
  Views.recording = (d) => {
    const time = h('b', 'g-tnum i-rec-time', '0:00');
    const stop = h('button', 'i-rec-stop', glyph('stop'));
    stop.type = 'button';
    stop.setAttribute('aria-label', 'Stop recording');
    stop.addEventListener('click', () => d.onStop && d.onStop());
    const line = rv(
      h('div', 'g-row i-rec', [h('span', 'i-rec-dot'), time, h('span', 'i-dim', d.where || 'DP-2, with system audio'), stop]),
      80,
      '0.94'
    );
    return {
      el: h('div', 'i-view-inner', line),
      w: 'fit',
      h: 32,
      radius: 16,
      setTime(s) {
        time.textContent = Math.floor(s / 60) + ':' + String(s % 60).padStart(2, '0');
      },
    };
  };

  // ColorRow.qml: the swatch, the hex, and what went to the clipboard.
  Views.picked = (d) => {
    const swatch = h('span', 'i-pick-swatch');
    swatch.style.background = d.hex;
    const line = h('div', 'g-row i-pick', [swatch, h('b', 'g-tnum', d.hex), h('span', 'i-dim', 'copied, also rgb and hsl')]);
    return { el: h('div', 'i-view-inner', rv(line, 80, '0.94')), w: 'fit', h: 32, radius: 16 };
  };
})();
