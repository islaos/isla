// Quick add's parser (quick-parse.js): "Coffee with Joana Friday 9:30 for 30 min #personal with meet" into title, day, time, length, calendar and Meet.
(function () {
  'use strict';

  const D = window.IslaParts.calDates;
  const DAYS = ['sunday', 'monday', 'tuesday', 'wednesday', 'thursday', 'friday', 'saturday'];
  const MONTHS = ['january', 'february', 'march', 'april', 'may', 'june', 'july', 'august', 'september', 'october', 'november', 'december'];
  const RELATIVE = { today: 0, tonight: 0, tomorrow: 1, 'day after tomorrow': 2 };

  // Cuts the first match of `re` that `accept` takes out of the sentence box `s`.
  function take(s, re, accept) {
    const g = new RegExp(re.source, re.flags.includes('g') ? re.flags : re.flags + 'g');
    for (let m = g.exec(s.text); m; m = g.exec(s.text)) {
      if (accept && !accept(m)) {
        g.lastIndex = m.index + 1;
        continue;
      }
      s.text = s.text.slice(0, m.index) + ' ' + s.text.slice(m.index + m[0].length);
      return m;
    }
    return null;
  }
  function first(s, rules) {
    for (const r of rules) {
      const m = take(s, r.re, r.accept);
      if (m) return r.make(m);
    }
    return null;
  }
  // 12 h clock: "9pm" is 21, "12am" is 0.
  function hour(h, ampm) {
    const a = (ampm || '').toLowerCase();
    if (a === 'pm' && h < 12) return h + 12;
    if (a === 'am' && h === 12) return 0;
    return h;
  }
  const minutes = (h, m, ampm) => hour(+h, ampm) * 60 + +(m || 0);
  const monthIndex = (w) => {
    const x = w.toLowerCase().replace(/\.$/, '');
    return MONTHS.findIndex((m) => m === x || m.slice(0, 3) === x);
  };
  const dayIndex = (w) => {
    const x = w.toLowerCase();
    return DAYS.findIndex((d) => d === x || d.slice(0, 3) === x);
  };

  const SPAN_RE = /\s(?:from\s)?(\d{1,2})(?:[:h](\d{2}))?\s?(am|pm)?\s?(?:to|until|till|-)\s?(\d{1,2})(?:[:h](\d{2}))?\s?(am|pm)?(?=\s)/i;
  const FOR_RE = /\s(?:for|lasting)\s(\d{1,2})\s?(?:(h|hr|hrs|hours?)\s?(\d{2})?|min(?:s|utes?)?)(?=\s)/i;
  // "from 2pm to 3:30pm": the start and the length (15 min at least).
  function spanOf(m) {
    const from = minutes(m[1], m[2], m[3] || m[6]);
    return { start: [Math.floor(from / 60), from % 60], min: Math.max(15, minutes(m[4], m[5], m[6]) - from) };
  }
  // "for 30 min", "for 1h30".
  const lengthOf = (m) => (m[2] ? +m[1] * 60 + +(m[3] || 0) : +m[1]);

  function parseLength(s, out) {
    const span = take(s, SPAN_RE);
    if (span) Object.assign(out, spanOf(span));
    const d = take(s, FOR_RE);
    if (d) out.min = lengthOf(d);
  }

  // A date ("Nov 15", "15 November", "the 15th"), then today or tomorrow, then a weekday (the next one).
  const DAY_RULES = [
    { re: /\s(?:on\s)?([a-z]{3,}\.?)\s(\d{1,2})(?:st|nd|rd|th)?(?=\s)/i, accept: (m) => monthIndex(m[1]) >= 0, make: (m, b) => new Date(b.getFullYear(), monthIndex(m[1]), +m[2]) },
    { re: /\s(?:on\s)?(?:the\s)?(\d{1,2})(?:st|nd|rd|th)?\s(?:of\s)?([a-z]{3,}\.?)(?=\s)/i, accept: (m) => monthIndex(m[2]) >= 0, make: (m, b) => new Date(b.getFullYear(), monthIndex(m[2]), +m[1]) },
    { re: /\s(?:on\s)?the\s(\d{1,2})(?:st|nd|rd|th)?(?=\s)|\s(\d{1,2})(?:st|nd|rd|th)(?=\s)/i, make: nthOf },
    { re: /\s(day after tomorrow|today|tonight|tomorrow)(?=\s)/i, make: (m, b) => D.addDays(b, RELATIVE[m[1].toLowerCase()]) },
    { re: /\s(?:on |this |next )?(sunday|monday|tuesday|wednesday|thursday|friday|saturday|sun|mon|tue|wed|thu|fri|sat)(?=\s)/i, make: weekdayOf },
  ];
  // "the 15th": this month, or the next once it has passed.
  function nthOf(m, b) {
    const d = +(m[1] || m[2]);
    return new Date(b.getFullYear(), b.getMonth() + (d < b.getDate() ? 1 : 0), d);
  }
  // "friday": the next one, a week on when it is today.
  function weekdayOf(m, b) {
    return D.addDays(b, (dayIndex(m[1]) - b.getDay() + 7) % 7 || 7);
  }

  function parseDay(s, base) {
    return first(s, DAY_RULES.map((r) => ({ re: r.re, accept: r.accept, make: (m) => r.make(m, base) })));
  }

  // A time needs "at", a colon, an "h" or am/pm: a bare number stays in the title.
  const TIMES = [/\s(?:at|from)\s(\d{1,2})(?:[:h](\d{2}))?\s?(am|pm)?(?=\s)/i, /\s(\d{1,2}):(\d{2})\s?(am|pm)?(?=\s)/i, /\s(\d{1,2})h(\d{2})?()(?=\s)/i, /\s(\d{1,2})()\s?(am|pm)(?=\s)/i]
    .map((re) => ({ re, accept: (m) => hour(+m[1], m[3]) < 24 && +(m[2] || 0) < 60, make: (m) => [hour(+m[1], m[3]), +(m[2] || 0)] }));

  // "#personal" -> its calendar (a name, or a word of it, starting so).
  function calendarOf(tag, calendars) {
    const t = tag.toLowerCase();
    if (t.length < 3) return null;
    return calendars.find((c) => c.name.toLowerCase().startsWith(t)) || calendars.find((c) => c.name.toLowerCase().split(' ').some((w) => w.startsWith(t))) || null;
  }

  // { title, day, start: [h, m] | null, min, allDay, tag, calendar, meet }.
  function parse(text, now, calendars) {
    const base = D.dayStart(now);
    const s = { text: ' ' + (text || '') + ' ' };
    const out = { title: '', day: null, start: null, min: 60, allDay: false, tag: '', calendar: null, meet: false };
    const tag = take(s, /\s#([A-Za-zÀ-ÿ]+)(?=\s)/i);
    if (tag) {
      out.tag = tag[1];
      out.calendar = calendarOf(tag[1], calendars);
    }
    out.meet = !!(take(s, /\s(?:with|on|via|over) (?:google )?meet(?=\s)/i) || take(s, /\s(?:video call|meet)(?=\s)/i));
    out.allDay = !!take(s, /\s(?:all[- ]day|the whole day)(?=\s)/i);
    parseLength(s, out);
    out.day = parseDay(s, base);
    out.start = out.start || first(s, TIMES);
    if (out.start && !out.day) out.day = base;
    if (out.allDay) out.start = null;
    const t = s.text.replace(/\s+/g, ' ').trim().replace(/\s(?:and|,)$/i, '');
    out.title = t.charAt(0).toUpperCase() + t.slice(1);
    return out;
  }

  // { start, end, allDay } of a parse, or null when the day or the time is missing.
  function range(q) {
    if (!q.day) return null;
    if (q.allDay) return { start: D.dayStart(q.day), end: D.addDays(D.dayStart(q.day), 1), allDay: true };
    if (!q.start) return null;
    const start = new Date(q.day.getFullYear(), q.day.getMonth(), q.day.getDate(), q.start[0], q.start[1]);
    return { start, end: new Date(start.getTime() + q.min * D.MIN), allDay: false };
  }

  window.IslaParts.calParse = { parse, range };
})();
