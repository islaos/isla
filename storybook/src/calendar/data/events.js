// The calendar stories' fictional data: two accounts, their calendars, the people and one week of events around a fixed now, Tuesday 6 October 2026 at 10:42.

// Story "now": every view reads it, never the wall clock.
export const now = { year: 2026, month: 9, day: 6, minutes: 10 * 60 + 42 };

export const accounts = [
  { id: 'work', name: 'Northwind Studio', address: 'mira@northwind.example' },
  { id: 'home', name: 'Personal', address: 'mira.lane@mail.example' },
];

// Each calendar wears one of the five tone tokens (proposed: Google's own
// colours do not keep contrast on both sheets).
export const calendars = [
  { id: 'work', name: 'Work', account: 'work', tone: 'accent' },
  { id: 'team', name: 'Design team', account: 'work', tone: 'attention' },
  { id: 'home', name: 'Personal', account: 'home', tone: 'success' },
  { id: 'family', name: 'Family', account: 'home', tone: 'warning' },
  { id: 'holidays', name: 'Holidays', account: 'home', tone: 'danger' },
];

export const people = {
  mira: { name: 'Mira Lane', you: true },
  tomas: { name: 'Tomas Reyes' },
  ines: { name: 'Ines Carvalho' },
  kofi: { name: 'Kofi Mensah' },
  yuki: { name: 'Yuki Hara' },
  lena: { name: 'Lena Brandt' },
  omar: { name: 'Omar Haddad' },
};

const t = (h, m = 0) => h * 60 + m;
const meet = (code) => `meet.example/${code}`;

// `day` is the offset from today (0 is Tuesday 6 October); `start` and
// `end` are minutes after midnight; `rsvp` is the viewer's answer.
export const events = [
  {
    id: 'standup-mon',
    cal: 'work',
    day: -1,
    start: t(9, 30),
    end: t(9, 45),
    title: 'Daily standup',
    meet: meet('qrd-wxe-ptn'),
    guests: ['tomas', 'ines', 'kofi'],
    repeat: 'Every weekday',
  },
  {
    id: 'crit',
    cal: 'team',
    day: -1,
    start: t(14),
    end: t(15, 30),
    title: 'Design critique',
    place: 'Room Atlas',
    guests: ['yuki', 'lena', 'ines'],
  },
  { id: 'gym-mon', cal: 'home', day: -1, start: t(19), end: t(20), title: 'Climbing gym' },
  {
    id: 'standup',
    cal: 'work',
    day: 0,
    start: t(9, 30),
    end: t(9, 45),
    title: 'Daily standup',
    meet: meet('qrd-wxe-ptn'),
    guests: ['tomas', 'ines', 'kofi'],
    repeat: 'Every weekday',
  },
  {
    id: 'review',
    cal: 'work',
    day: 0,
    start: t(11),
    end: t(11, 45),
    title: 'Onboarding flow review',
    meet: meet('hvb-kpa-zue'),
    guests: ['tomas', 'ines', 'yuki', 'omar', 'lena'],
    rsvp: 'yes',
    reminder: '10 minutes before',
    notes: 'Walk through the new sign up screens. Bring the drop-off numbers from last sprint.',
  },
  {
    id: 'lunch',
    cal: 'home',
    day: 0,
    start: t(12, 30),
    end: t(13, 30),
    title: 'Lunch with Kofi',
    place: 'Casa Verde',
    guests: ['kofi'],
  },
  { id: 'focus', cal: 'work', day: 0, start: t(14), end: t(16), title: 'Focus: icon set', busy: 'free' },
  {
    id: 'one-on-one',
    cal: 'work',
    day: 0,
    start: t(16, 30),
    end: t(17),
    title: '1:1 with Tomas',
    meet: meet('mnz-qtc-oie'),
    guests: ['tomas'],
  },
  { id: 'pickup', cal: 'family', day: 0, start: t(18), end: t(18, 30), title: 'School pick up' },
  {
    id: 'standup-wed',
    cal: 'work',
    day: 1,
    start: t(9, 30),
    end: t(9, 45),
    title: 'Daily standup',
    meet: meet('qrd-wxe-ptn'),
    guests: ['tomas', 'ines', 'kofi'],
    repeat: 'Every weekday',
  },
  {
    id: 'workshop',
    cal: 'team',
    day: 1,
    start: t(10),
    end: t(12, 30),
    title: 'Motion workshop',
    place: 'Studio 2',
    guests: ['yuki', 'lena', 'omar', 'ines'],
  },
  { id: 'dentist', cal: 'home', day: 1, start: t(15), end: t(16), title: 'Dentist', place: 'Rua das Flores 12' },
  {
    id: 'standup-thu',
    cal: 'work',
    day: 2,
    start: t(9, 30),
    end: t(9, 45),
    title: 'Daily standup',
    meet: meet('qrd-wxe-ptn'),
    guests: ['tomas', 'ines', 'kofi'],
    repeat: 'Every weekday',
  },
  {
    id: 'planning',
    cal: 'work',
    day: 2,
    start: t(13),
    end: t(14, 30),
    title: 'Sprint planning',
    meet: meet('rto-plk-asd'),
    guests: ['tomas', 'ines', 'kofi', 'omar'],
  },
  { id: 'birthday', cal: 'family', day: 2, allDay: true, title: 'Grandma Rosa turns 80' },
  {
    id: 'standup-fri',
    cal: 'work',
    day: 3,
    start: t(9, 30),
    end: t(9, 45),
    title: 'Daily standup',
    meet: meet('qrd-wxe-ptn'),
    guests: ['tomas', 'ines', 'kofi'],
    repeat: 'Every weekday',
  },
  {
    id: 'demo',
    cal: 'work',
    day: 3,
    start: t(15),
    end: t(16),
    title: 'Friday demo',
    meet: meet('fdm-wqa-yui'),
    guests: ['tomas', 'ines', 'kofi', 'yuki', 'lena', 'omar'],
  },
  {
    id: 'dinner',
    cal: 'home',
    day: 3,
    start: t(20),
    end: t(22),
    title: 'Dinner at Lena and Omar',
    place: 'Avenida Central 400',
  },
  { id: 'market', cal: 'home', day: 4, start: t(9), end: t(10, 30), title: 'Farmers market' },
  { id: 'holiday', cal: 'holidays', day: 5, allDay: true, title: 'Harvest Day' },
  { id: 'hike', cal: 'family', day: 5, start: t(8), end: t(13), title: 'Hike, Serra trail' },
];

export const calendarOf = (event) => calendars.find((c) => c.id === event.cal);
export const accountOf = (event) => accounts.find((a) => a.id === calendarOf(event)?.account);

// The rest of October for the month view: the weekday standup on every
// other week, and a few one-off events.
const standups = Array.from({ length: 42 }, (_, i) => i - 8)
  .filter((d) => (d < -1 || d > 3) && [1, 2, 3, 4, 5].includes(new Date(now.year, now.month, now.day + d).getDay()))
  .map((d) => ({
    id: `standup-${d}`,
    cal: 'work',
    day: d,
    start: t(9, 30),
    end: t(9, 45),
    title: 'Daily standup',
    meet: meet('qrd-wxe-ptn'),
    repeat: 'Every weekday',
  }));

export const monthExtras = [
  ...standups,
  { id: 'retro', cal: 'team', day: -5, start: t(16), end: t(17), title: 'Retro' },
  { id: 'flight', cal: 'home', day: 10, allDay: true, title: 'Trip to the coast' },
  { id: 'flight-2', cal: 'home', day: 11, allDay: true, title: 'Trip to the coast' },
  { id: 'offsite', cal: 'work', day: 15, start: t(9), end: t(17), title: 'Team offsite' },
  { id: 'vet', cal: 'family', day: 15, start: t(18), end: t(18, 30), title: 'Vet, Biscuit' },
  { id: 'review-q', cal: 'work', day: 16, start: t(14), end: t(15), title: 'Quarter review' },
  { id: 'concert', cal: 'home', day: 19, start: t(21), end: t(23), title: 'Concert' },
  { id: 'payday', cal: 'home', day: 24, allDay: true, title: 'Rent due' },
];
