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
  const tile = (ic, t, sub, on) =>
    `<span class="tile${on ? ' on' : ''}">${g(ic)}<span class="tt"><b>${t}</b><span>${sub}</span></span></span>`;

  const STATES = {
    edge: { w: 24, h: 0, r: 0, html: '' },
    drop: { w: 32, h: 32, r: 16, html: '' },
    rest: { w: 68, h: 32, r: 16, html: '<div class="v-rest"><b class="clk"></b></div>' },
    restmusic: { w: 120, h: 32, r: 16, html: `<div class="v-rest">${cover(18)}<b class="clk"></b>${wave()}</div>` },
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
    control: {
      w: 430,
      h: 196,
      r: 28,
      html: `<div class="v-cc"><div class="grid">${tile('wifi', T('v.wifi'), T('v.wifiSub'), true)}${tile('bt', T('v.bt'), T('v.btSub'), true)}${tile('moon', T('v.night'), T('v.off'))}${tile('cup', T('v.awake'), T('v.off'))}${tile('shield', T('v.vpn'), T('v.off'))}${tile('mic', T('v.mic'), T('v.on'), true)}</div><div class="sl">${g('vol')}<span class="bar"><i style="transform:scaleX(.62)"></i></span></div><div class="sl">${g('sun')}<span class="bar"><i style="transform:scaleX(.8)"></i></span></div></div>`,
    },
  };

  const keysHTML = (k) => k.map((x) => (x === '/' ? `<span class="or">${T('ui.or')}</span>` : `<kbd>${x}</kbd>`)).join('');
  const esc = (s) => s.replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' })[c]);

  window.Respiro = { g, keysHTML, esc, STATES, SH, MAXW, MAXH };
})();
