// The island's views, one per state, with the glyph and key helpers the page shares. Songs, messages
// and people in them are made up. Runs first; island.js, page.js and sections.js read window.Respiro.
(function () {
  'use strict';

  const T = window.I18N.t;
  const SH = 9;
  const MAXW = 470;
  const MAXH = 220;

  const g = (n) => `<svg aria-hidden="true"><use href="#g-${n}"/></svg>`;
  const wave = () => '<span class="wave"><i></i><i></i><i></i><i></i></span>';
  const cover = (sz, tone = '#4d5b27') =>
    `<span class="cov" style="width:${sz}px;height:${sz}px;border-radius:${Math.round(sz * 0.24)}px;--tone:${tone}">${g('note')}</span>`;

  const STATES = {
    edge: { w: 24, h: 0, r: 0, html: '' },
    drop: { w: 32, h: 32, r: 16, html: '' },
    rest: { w: 68, h: 32, r: 16, html: '<div class="v-rest"><b class="clk"></b></div>' },
    restmusic: { w: 120, h: 32, r: 16, html: `<div class="v-rest">${cover(18)}<b class="clk"></b>${wave()}</div>` },
    // Scrolled: just the clock, low enough to sit over nothing being read.
    tab: { w: 56, h: 20, r: 10, html: '<div class="v-rest v-tab"><b class="clk"></b></div>' },
    music: {
      w: 360,
      h: 56,
      r: 26,
      html: `<div class="v-peek">${cover(38)}<span class="t"><b>${T('v.song')}</b><span>${T('v.artist')}</span></span>${wave()}</div>`,
    },
    message: {
      w: 430,
      h: 120,
      r: 28,
      html: `<div class="v-msg"><img src="/assets/img/icons/slack.svg" width="40" height="40" alt=""><div class="m"><div class="h"><b>${T('v.channel')}</b><span class="ct">+2</span><span class="tm">${T('v.now')}</span></div><p>${T('v.msg')}</p><div class="acts"><span>${T('v.reply')}</span><span>${T('v.markRead')}</span></div></div></div>`,
    },
    meeting: {
      w: 360,
      h: 56,
      r: 26,
      html: `<div class="v-peek tight"><span class="ring"><svg viewBox="0 0 38 38" aria-hidden="true"><circle cx="19" cy="19" r="16" stroke="rgba(255,255,255,.15)"/><circle cx="19" cy="19" r="16" stroke="#fb9769" stroke-dasharray="100.5" stroke-dashoffset="33" stroke-linecap="round"/></svg>10</span><span class="t"><b>${T('v.meetTitle')}</b><span>${T('v.meetSub')}</span></span><span class="jp">${T('v.join')}</span></div>`,
    },
    switch: {
      w: 360,
      h: 56,
      r: 26,
      html: `<div class="v-peek"><span class="ico">${g('snow')}</span><span class="t"><b>${T('v.switching')}</b><span class="num sw-txt">${T('v.building', { n: 412, total: 1203 })}</span><span class="bar"><i class="sw-bar" style="transform:scaleX(.342)"></i></span></span></div>`,
    },
  };

  const esc = (s) => s.replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' })[c]);

  window.Respiro = { g, esc, STATES, SH, MAXW, MAXH };
})();
