// Settings, Keyboard: the layouts in Hyprland's order with the active one marked and Move up on the rest, and Next layout's key (apps/settings/pages/keyboard/).
(function () {
  'use strict';

  const { h } = window.Isla;
  const st = window.IslaParts.st;

  const defaults = () => ({
    layouts: [
      { name: 'English (US)', code: 'us', variant: '' },
      { name: 'Portuguese (Brazil)', code: 'br', variant: 'abnt2' },
      { name: 'English (US, intl., with dead keys)', code: 'us', variant: 'intl' },
    ],
    active: 0,
  });

  window.IslaParts.stPages.keyboard = (c) => {
    const p = c.state('keyboard', defaults);
    const rows = p.layouts.map((l, i) => {
      const end = [];
      if (i === p.active) end.push(h('b', 'st-active', 'Active'));
      if (i > 0) {
        end.push(st.pill('Move up', { small: true, key: 'up-' + l.name, onClick: () => {
          const [moved] = p.layouts.splice(i, 1);
          p.layouts.splice(i - 1, 0, moved);
          // A new order: the keyboards start on its first layout.
          p.active = 0;
          c.redraw();
        } }));
      }
      return st.row({ glyph: 'translate', title: l.name, sub: l.variant ? l.code + ', ' + l.variant : l.code, end });
    });
    // Super+Space steps the layout here too, as the island's OSD shows.
    const next = st.button('st-keylink', st.keycap('Super+Space'), () => {
      p.active = (p.active + 1) % p.layouts.length;
      c.toast(p.layouts[p.active].name);
      c.redraw();
    }, 'next-layout');
    next.setAttribute('aria-label', 'Next layout, Super+Space');
    return st.page([st.group([
      st.caption('Layouts, in order'),
      ...rows,
      st.row({ title: 'Next layout', sub: 'Shows the layout on the island', end: [next] }),
      st.hint('The first layout is the one a new keyboard starts with. Your order holds until the Nix config lists other layouts.'),
    ])]);
  };
})();
