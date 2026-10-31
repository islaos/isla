// Words the Mail views show (mail-format.js, draft.js): names, list and message dates, sizes, Re: and Fwd:, the reply draft.
(function () {
  'use strict';

  const MONTHS = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  const DAYS = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
  const pad = (n) => String(n).padStart(2, '0');

  function name(p) {
    if (!p) return '';
    if (p.name) return p.name;
    const email = p.email || '';
    return email.includes('@') ? email.split('@')[0] : email;
  }
  function first(p) {
    const n = name(p).trim();
    const space = n.indexOf(' ');
    return n.includes('@') || space < 0 ? n : n.slice(0, space);
  }
  // One full name, else first names ("Noor, me").
  const people = (list) => ((list || []).length === 1 ? name(list[0]) : (list || []).map(first).join(', '));
  const recipients = (list) => (list || []).map(name).join(', ');
  const full = (p) => (!p ? '' : p.name && p.email ? `${p.name} <${p.email}>` : p.email || p.name || '');

  const sameDay = (a, b) => a.getFullYear() === b.getFullYear() && a.getMonth() === b.getMonth() && a.getDate() === b.getDate();
  const hm = (d) => pad(d.getHours()) + ':' + pad(d.getMinutes());

  // A list row's date: the time today, "Oct 12" this year, the short date before.
  function listDate(ms, now) {
    const d = new Date(ms);
    const n = now || new Date();
    if (sameDay(d, n)) return hm(d);
    if (d.getFullYear() === n.getFullYear()) return MONTHS[d.getMonth()] + ' ' + d.getDate();
    return d.getMonth() + 1 + '/' + d.getDate() + '/' + String(d.getFullYear()).slice(2);
  }

  // A message's date: "Wed, Oct 29, 14:05".
  function messageDate(ms, now) {
    const d = new Date(ms);
    const n = now || new Date();
    const day = DAYS[d.getDay()] + ', ' + MONTHS[d.getMonth()] + ' ' + d.getDate() + (d.getFullYear() === n.getFullYear() ? '' : ', ' + d.getFullYear());
    return day + ', ' + hm(d);
  }

  function size(bytes) {
    const b = Number(bytes) || 0;
    if (b < 1024) return b + ' B';
    if (b < 1048576) return Math.round(b / 1024) + ' KB';
    return (b / 1048576).toFixed(1) + ' MB';
  }

  // Re: and Fwd: once, never stacked.
  function subjectFor(mode, subject) {
    const s = String(subject || '');
    if (mode === 'forward') return /^fwd?:/i.test(s) ? s : 'Fwd: ' + s;
    return /^re:/i.test(s) ? s : 'Re: ' + s;
  }

  const same = (a, b) => String(a || '').toLowerCase() === String(b || '').toLowerCase();
  function without(list, emails) {
    const out = [];
    for (const p of list || []) {
      if (!p || !p.email || emails.some((e) => same(e, p.email)) || out.some((o) => same(o.email, p.email))) continue;
      out.push({ name: p.name || '', email: p.email });
    }
    return out;
  }

  // draft.js: reply, reply all or forward, prefilled from the message answered.
  function makeDraft(mode, msg, me) {
    const to = mode === 'forward' ? [] : same(msg.from.email, me) ? without(msg.to, [me]) : without([msg.from], [me]);
    const cc = mode === 'replyAll' ? without((msg.to || []).concat(msg.cc || []), [me].concat(to.map((p) => p.email))) : [];
    return { mode, to, cc, bcc: [], subject: subjectFor(mode, msg.subject), text: '' };
  }

  const isAddress = (text) => /^[^\s@<>]+@[^\s@<>]+\.[^\s@<>]+$/.test(String(text || '').trim());

  window.IslaParts.mailFormat = { name, first, people, recipients, full, listDate, messageDate, size, subjectFor, makeDraft, isAddress };
})();
