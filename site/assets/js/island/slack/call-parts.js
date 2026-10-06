// What the call glance's row, mini and card share: the call data with its defaults, the clock, the live dot and avatars.
(function () {
  'use strict';

  const { h, glyph } = window.Isla;

  const DEFAULT_HUDDLE = { where: '#design', people: ['Priya', 'Jonas', 'Noor'], tones: ['#c061cb', '#62a0ea', '#e5a50a'] };

  // LiveStyle.clockText: m:ss under an hour, then h:mm:ss.
  function clock(seconds) {
    const s = Math.max(0, Math.floor(seconds || 0));
    const mm = Math.floor((s % 3600) / 60);
    const ss = String(s % 60).padStart(2, '0');
    return s >= 3600 ? Math.floor(s / 3600) + ':' + String(mm).padStart(2, '0') + ':' + ss : mm + ':' + ss;
  }

  // The call glance's data (Calls.qml) from the page's sample object:
  // `d.huddle` (where, people, tones) and `d.state` (ringing, live,
  // sharing or ended), with every other key defaulted.
  function callOf(d) {
    const hd = d.huddle || DEFAULT_HUDDLE;
    const people = (hd.people || []).map((name, i) => ({
      name,
      tone: (hd.tones || [])[i] || 'var(--accent)',
      speaking: i === (d.speaker === undefined ? 0 : d.speaker),
    }));
    return {
      state: d.state || 'live',
      where: hd.where || '',
      caller: d.caller || (people[0] ? people[0].name : 'Slack'),
      people: [{ name: 'You', tone: 'var(--accent)', me: true }].concat(people),
      elapsed: d.elapsed === undefined ? 312 : d.elapsed,
      endedMin: d.endedMin === undefined ? 8 : d.endedMin,
      muted: !!d.muted,
      video: !!d.video,
      sharing: d.state === 'sharing' || !!d.sharing,
      emit: (id) => d.onAction && d.onAction(id),
    };
  }

  // The 8 px success dot with its halo (LiveDot.qml); `danger` pulses red.
  function liveDot(tone) {
    return h('span', 'i-call-dot' + (tone ? ' is-' + tone : ''));
  }

  // A person's picture: initials on their tone, mixed into the sheet.
  function avatar(person, size) {
    const node = h('span', 'i-call-av', person.me ? 'Y' : person.name.charAt(0));
    node.style.setProperty('--tone', person.tone);
    node.style.width = node.style.height = size + 'px';
    node.style.fontSize = Math.round(size * 0.4) + 'px';
    node.setAttribute('aria-hidden', 'true');
    return node;
  }

  // A real button holding one glyph, labelled for screen readers.
  function glyphButton(cls, icon, label, onClick) {
    const b = h('button', cls, glyph(icon));
    b.type = 'button';
    b.setAttribute('aria-label', label);
    b.title = label;
    b.addEventListener('click', (e) => {
      e.stopPropagation();
      onClick();
    });
    return b;
  }

  window.IslaParts.call = { DEFAULT_HUDDLE, clock, callOf, liveDot, avatar, glyphButton };
})();
