// The on-screen displays: the volume bar on its own spring and the keyboard layout.
(function () {
  'use strict';

  const { Views, Spring, Ticker, G, h, glyph, rv } = window.Isla;

  // VolumeOsdView.qml: 300 by 40, the fill chases the level on its own spring.
  Views.volume = (d) => {
    const fill = h('span', 'i-bar-fill');
    const value = h('b', 'i-osd-value', '');
    const icon = glyph('volume_high');
    const row = rv(h('div', 'i-osd', [icon, h('span', 'i-bar i-bar-osd', fill), value]), 70, '0.92');
    const spring = new Spring(d.level === undefined ? 0.4 : d.level, 0.32, 0.86, 0.002);
    const paint = () => {
      fill.style.width = Math.max(0, Math.min(1, spring.value)) * 100 + '%';
      value.textContent = Math.round(spring.target * 100) + '%';
      icon.textContent = spring.target < 0.34 ? G.volume_low : spring.target < 0.67 ? G.volume_medium : G.volume_high;
    };
    paint();
    return {
      el: h('div', 'i-view-inner', row),
      w: 300,
      h: 40,
      radius: 20,
      setLevel(level) {
        spring.set(level);
        paint();
        Ticker.add((dt) => {
          spring.step(dt);
          paint();
          return spring.moving;
        });
      },
    };
  };

  // LayoutOsdView.qml: Super+Space, a keyboard glyph, the layout code in the
  // accent and its full name; at least 220 wide, 40 tall.
  Views.layout = (d) => {
    const code = h('b', 'i-kb-code', d.code || 'US');
    const name = h('span', 'i-kb-name', d.name || 'English (US)');
    const row = rv(h('div', 'i-kb', [glyph('keyboard'), code, name]), 60, '0.92');
    const view = {
      el: h('div', 'i-view-inner', row),
      w: 'fit',
      minW: 220,
      pad: 32,
      h: 40,
      radius: 20,
      onResize: null,
      setLayout(c, n) {
        code.textContent = c;
        name.textContent = n;
        if (view.onResize) view.onResize();
      },
    };
    return view;
  };
})();
