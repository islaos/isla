// Settings, About: the NixOS generation, the nixpkgs date, Hyprland, Isla, Quickshell and the GPU driver, read each time it opens (apps/settings/pages/about/).
(function () {
  'use strict';

  const { h } = window.Isla;
  const st = window.IslaParts.st;

  // about.js's "2 h ago", "6 days ago".
  function ago(ms) {
    const m = Math.max(0, Math.round((Date.now() - ms) / 60000));
    if (m < 60) return m <= 1 ? 'just now' : m + ' min ago';
    const hours = Math.round(m / 60);
    return hours < 48 ? hours + ' h ago' : Math.round(hours / 24) + ' days ago';
  }

  // An invented machine: switched two hours ago on a week old nixpkgs.
  function rows() {
    const switched = Date.now() - 2 * 3600e3;
    const nixpkgs = new Date(Date.now() - 7 * 864e5);
    const day = nixpkgs.toLocaleDateString(undefined, { dateStyle: 'short' });
    return [
      ['NixOS generation', '214, switched ' + ago(switched)],
      ['nixpkgs', 'From ' + day + ', ' + ago(nixpkgs.getTime())],
      ['Hyprland', '0.51.1, 71a1216'],
      ['Isla', '4c81d0e'],
      ['Quickshell', '0.2.1, revision 6e3a1f0'],
      ['GPU driver', 'AMD 6.12.9, AMD Radeon RX 7800 XT'],
    ];
  }

  window.IslaParts.stPages.about = (c) => {
    const p = c.state('about', () => ({ read: false }));
    // facts.sh answers once per opening; until then, the loading bar.
    if (!c.timers.length) p.read = false;
    if (!p.read) {
      c.later(() => {
        p.read = true;
        c.redraw();
      }, 450);
      return st.page([st.group(h('div', 'st-loadrow', [h('i', 'st-loading is-wide'), h('span', null, 'Reading the versions')]))]);
    }
    return st.page([st.group(rows().map(([title, sub]) => st.row({ title, sub })))]);
  };
})();
