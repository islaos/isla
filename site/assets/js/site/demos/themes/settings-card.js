// The Island settings card's Appearance and Size groups as an island view, mirroring the themes demo's controls.
(function () {
  'use strict';

  const { Views, h, glyph, rv } = window.Isla;

  // Segmented.qml: labelled values on a fill track, the chosen one on the
  // accent tint, ink and bold.
  function segmented(options, current) {
    return h(
      'span',
      'i-set-seg',
      options.map(([value, label]) => h('span', value === current ? 'is-on' : null, label))
    );
  }

  // ThemeSwatch: a theme in miniature, its sheet, a raised block with an
  // ink bar and an accent dot, 28 x 18; `colors` is [sheet, raised, ink,
  // accent]. The demo's theme chips draw it too.
  function swatch(colors) {
    const s = h('span', 'i-set-swatch', [h('i', 'i-set-swatch-block', h('i', 'i-set-swatch-bar')), h('i', 'i-set-swatch-dot')]);
    s.setAttribute('aria-hidden', 'true');
    ['--sw-sheet', '--sw-raised', '--sw-ink', '--sw-accent'].forEach((k, i) => s.style.setProperty(k, colors[i]));
    return s;
  }
  window.IslaParts.themeSwatch = swatch;

  function chips(themes, current) {
    return h(
      'span',
      'i-set-chips',
      themes.map((t) => h('span', 'i-set-chip' + (t.id === current ? ' is-on' : ''), [swatch(t.swatch), t.name]))
    );
  }

  // SettingRow.qml: a bold title and a dim line, the control at the right
  // or, `stacked`, under the text at full width.
  function row(title, sub, control, stacked) {
    const text = h('span', 'i-set-text', [h('b', null, title), sub ? h('small', null, sub) : null]);
    return h('div', 'i-set-row' + (stacked ? ' is-stacked' : ''), [text, control]);
  }

  const percent = (values) => values.map((v) => [v, Math.round(v * 100) + '%']);

  function appearance(d) {
    const open = h('span', 'i-set-open', [glyph('folder_open'), 'Open']);
    return rv(
      h('div', 'i-set-card', [
        row(
          'Appearance',
          'Automatic follows the system (Super+Shift+T)',
          segmented(
            [
              ['auto', 'Automatic'],
              ['light', 'Light'],
              ['dark', 'Dark'],
            ],
            d.appearance
          )
        ),
        row('Light theme', null, chips(d.light, d.lightTheme), true),
        row('Dark theme', null, chips(d.dark, d.darkTheme), true),
        row('Open themes folder', 'Your own themes: JSON files', open),
      ]),
      80,
      '0.97'
    );
  }

  function sizes(d) {
    const group = h('div', 'i-set-card', [
      row(
        'Interface size',
        'The whole island. Super+Alt+= and Super+Alt+- change it, Super+Alt+0 resets to 100%',
        segmented(percent([0.9, 1, 1.1, 1.25, 1.5]), d.ui),
        true
      ),
      row('Text size', 'On top of the interface size', segmented(percent([0.9, 1, 1.15, 1.3, 1.5]), d.text), true),
      row(
        'Notifications',
        'How much larger than the rest they open',
        segmented(
          [
            [1, 'Normal'],
            [1.2, 'Large'],
            [1.4, 'Larger'],
          ],
          d.notice
        )
      ),
    ]);
    return rv(group, 100, '0.97');
  }

  // SettingsView.qml: the card's head, then its groups in a scroller (the
  // real card scrolls under a mask past the screen's room). `scrollTo`
  // brings a group into view: 'appearance' or 'size'.
  Views.island_settings = (d) => {
    const head = rv(
      h('div', 'i-set-head', [
        h('span', 'i-set-head-mark', glyph('cog')),
        h('span', 'i-set-text', [h('b', null, 'Island settings'), h('small', null, 'Applies to every monitor')]),
      ]),
      60
    );
    const groups = { appearance: appearance(d), size: sizes(d) };
    const scroller = h('div', 'i-set-scroll', [head, groups.appearance, groups.size]);
    const el = h('div', 'i-view-inner i-set', scroller);
    const scrollTo = (name) => {
      const top = name === 'size' ? groups.size.offsetTop - 8 : 0;
      scroller.scrollTo({ top, behavior: window.Isla.reduced() ? 'auto' : 'smooth' });
    };
    return { el, w: 420, h: 470, radius: 34, scroller, scrollTo };
  };
})();
