// The fictional people and facts both screens show: three accounts on the machine, what the lock may know about the day, and the one password the mock accepts.

export const password = 'isla';

// `id`, `name` (the avatar and the name line), `handle` (the account).
export const people = [
  { id: 'mara', name: 'Mara Ellis', handle: 'mara' },
  { id: 'jon', name: 'Jon Park', handle: 'jon' },
  { id: 'ines', name: 'Ines Rao', handle: 'ines' },
];

// The clock stands still at 9:41 so every frame of a story is the same.
export const when = { time: '9:41', date: 'Monday, December 21' };

// What the lock's own screen adds: weather under the date, a track, the
// notifications held back (LockFacts.qml).
export const facts = {
  weather: 'Partly cloudy, 18 degrees',
  media: { title: 'Harbor Lights', artist: 'Tidewater' },
  hidden: 3,
};

export const layouts = ['US', 'BR'];
