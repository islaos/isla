// The meeting glance's shared parts: the live meeting built from SAMPLE.next, its time formats, the ring, faces and buttons.
(function () {
  'use strict';

  const { h, glyph } = window.Isla;
  const MIN = 60000;

  // Invented people for the invite list: the organizer first, then the rest.
  const PEOPLE = ['Noor Haddad', 'Jonas Weber', 'Priya Raman', 'Mei Tanaka', 'Tomás Ruiz', 'Ade Okafor', 'Lena Varga', 'Ravi Menon'];
  const ACCOUNT = { id: 'work', label: 'Work', tone: '#62a0ea', email: 'you@work.example', glyph: 'briefcase' };
  const CODE = 'dsr-kqfm-wto';
  // A phase's moment when the caller gives none (ms; lead = start - now).
  const LEADS = { arrive: 9.7 * MIN, count: 6.5 * MIN, wait: 108000, start: -42000, late: -3 * MIN, lateMin: -11 * MIN };

  const pad = (n) => String(n).padStart(2, '0');
  const hm = (ms) => {
    const d = new Date(ms);
    return pad(d.getHours()) + ':' + pad(d.getMinutes());
  };
  function clock(ms) {
    const s = Math.max(0, Math.ceil(ms / 1000));
    const hr = Math.floor(s / 3600), m = Math.floor((s % 3600) / 60), r = s % 60;
    return hr ? hr + ':' + pad(m) + ':' + pad(r) : m + ':' + pad(r);
  }
  const dur = (min) => (min < 60 ? min + ' min' : Math.floor(min / 60) + 'h' + (min % 60 ? pad(min % 60) : ''));
  function rel(ms) {
    const min = Math.round(ms / MIN);
    if (Math.abs(min) < 1) return 'now';
    return min > 0 ? 'in ' + dur(min) : dur(-min) + ' ago';
  }
  const nick = (title) => (title || '').split(/ · |: |, /)[0];
  const first = (name) => (name || '').split(' ')[0];
  const initials = (name) => name.split(' ').filter(Boolean).slice(0, 2).map((w) => w[0]).join('').toUpperCase();
  function hueOf(name) {
    let x = 0;
    for (const ch of name) x = (x * 31 + ch.codePointAt(0)) % 360;
    return x;
  }
  function at(time) {
    const [hr, m] = String(time || '14:00').split(':').map(Number);
    const d = new Date();
    d.setHours(hr, m, 0, 0);
    return d.getTime();
  }

  // The invite: `people` in all, me included, `accepted` of the others
  // said yes, the next one maybe, the rest have not answered.
  function attendees(people, accepted) {
    const list = [{ name: 'You', self: true, response: 'accepted' }];
    for (let i = 0; i < Math.max(0, people - 1); i++) {
      const response = i < accepted ? 'accepted' : i === accepted ? 'tentative' : 'needsAction';
      list.push({ name: PEOPLE[i % PEOPLE.length], response, organizer: i === 0 });
    }
    return list;
  }

  // The event from the sample's next one (`d.next`), on the work account.
  function eventOf(d) {
    const n = d.next || {};
    const acct = Object.assign({}, ACCOUNT, (d.accounts || []).find((a) => a.id === ACCOUNT.id) || {});
    const start = at(n.time);
    const people = n.people || 6;
    return {
      title: n.title || 'Design review',
      start,
      end: n.end ? at(n.end) : start + 45 * MIN,
      where: n.where || 'Google Meet',
      color: acct.tone,
      accountLabel: acct.label,
      account: acct.email,
      accountGlyph: acct.glyph,
      organizer: { name: PEOPLE[0] },
      attendees: attendees(people, n.accepted === undefined ? people - 2 : n.accepted),
      meetCode: CODE,
    };
  }

  // The live meeting a view reads: `d.lead` (ms to the start), `d.elapsed`
  // (ms in the call), `d.endedMin`; each has a default for `d.phase`.
  function meetingOf(d) {
    const phase = d.phase || 'count';
    return {
      phase,
      event: eventOf(d),
      lead: d.lead === undefined ? LEADS[phase] || 0 : d.lead,
      elapsed: d.elapsed === undefined ? 340000 : d.elapsed,
      endedMin: d.endedMin || 15,
      multiAccount: (d.accounts || [1, 2]).length > 1,
    };
  }

  const others = (e) => e.attendees.filter((a) => !a.self);
  function rsvpSummary(e) {
    const count = (r) => others(e).filter((a) => a.response === r).length;
    const bits = [];
    if (count('accepted')) bits.push(count('accepted') + ' accepted');
    if (count('tentative')) bits.push(count('tentative') + ' maybe');
    if (count('declined')) bits.push(count('declined') + ' declined');
    if (count('needsAction')) bits.push(count('needsAction') + ' no reply');
    return bits.join(' · ');
  }

  // A ring filling clockwise from the top (Ring.qml): track on fill hover.
  function ring(size, stroke, tone) {
    const NS = 'http://www.w3.org/2000/svg';
    const svg = document.createElementNS(NS, 'svg');
    svg.setAttribute('class', 'i-mring');
    svg.setAttribute('viewBox', `0 0 ${size} ${size}`);
    svg.setAttribute('width', size);
    svg.setAttribute('height', size);
    svg.setAttribute('aria-hidden', 'true');
    svg.style.setProperty('--tone', tone);
    const circle = (cls) => {
      const c = document.createElementNS(NS, 'circle');
      c.setAttribute('class', cls);
      c.setAttribute('cx', size / 2);
      c.setAttribute('cy', size / 2);
      c.setAttribute('r', (size - stroke) / 2);
      c.setAttribute('stroke-width', stroke);
      c.setAttribute('pathLength', 100);
      svg.append(c);
      return c;
    };
    circle('i-mring-track');
    const arc = circle('i-mring-arc');
    svg.set = (f) => {
      const k = Math.max(0, Math.min(1, f)) * 100;
      arc.style.strokeDasharray = k > 0.1 ? `${k} 100` : '0 100';
    };
    return svg;
  }

  // Initials discs of who accepted (Faces.qml): the API has no pictures.
  function faces(e, max) {
    const yes = others(e).filter((a) => a.response === 'accepted');
    const row = h('span', 'i-mfaces');
    for (const a of yes.slice(0, max)) {
      const disc = h('span', 'i-mface', initials(a.name));
      disc.style.setProperty('--tone', `hsl(${hueOf(a.name)} 60% 60%)`);
      row.append(disc);
    }
    if (yes.length > max) row.append(h('span', 'i-mface is-more', '+' + (yes.length - max)));
    row.setAttribute('aria-hidden', 'true');
    return row;
  }

  // The calendar's pill button (CalButton.qml): size sm, md or lg; look
  // accent, plain or ghost; `pulse` the Join halo.
  function button(label, opts, run) {
    const o = opts || {};
    const b = h('button', `i-mbtn is-${o.size || 'md'} is-${o.look || 'plain'}`, [o.icon ? glyph(o.icon) : null, label]);
    b.type = 'button';
    if (o.aria) b.setAttribute('aria-label', o.aria);
    b.addEventListener('click', (ev) => {
      ev.stopPropagation();
      if (run) run(ev);
    });
    return b;
  }

  function accountMark(m) {
    if (!m.multiAccount) return null;
    const mark = glyph(m.event.accountGlyph, 'i-macct');
    mark.title = 'Account ' + m.event.accountLabel;
    return mark;
  }

  window.IslaParts.meet = { MIN, hm, clock, dur, rel, nick, first, meetingOf, rsvpSummary, ring, faces, button, accountMark };
})();
