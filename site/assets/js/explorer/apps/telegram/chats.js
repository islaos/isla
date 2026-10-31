// Telegram's invented people, folders and chats, the start of the shared IslaParts.tg.
(function () {
  'use strict';

  // Nobody here is real; the visitor is Sam Rivera.
  const PEOPLE = {
    ines: { name: 'Ines Calder', tone: '#e66a50' },
    dario: { name: 'Dario Pell', tone: '#3a9a7a' },
    yusuf: { name: 'Yusuf Arslan', tone: '#62a0ea' },
    hana: { name: 'Hana Sato', tone: '#c061cb' },
    leo: { name: 'Leo Brandt', tone: '#d38b2a' },
    vera: { name: 'Vera Nilsen', tone: '#5d8a3a' },
  };

  // `kind` files each chat in its folder; listed latest first.
  const CHATS = [
    { id: 'ines', kind: 'personal', name: 'Ines Calder', tone: '#e66a50', status: 'last seen recently', pinned: true },
    { id: 'rooftop', kind: 'group', name: 'Rooftop Garden', tone: '#4f9a52', status: '6 members, 2 online' },
    { id: 'bookclub', kind: 'group', name: 'Page 214 Book Club', tone: '#8a7cf0', status: '9 members, 3 online' },
    { id: 'dario', kind: 'personal', name: 'Dario Pell', tone: '#3a9a7a', status: 'online' },
    { id: 'harbor', kind: 'channel', name: 'Harbor Line Ferries', tone: '#2f7fb5', status: '4,812 subscribers', muted: true, unread: 3 },
    { id: 'yusuf', kind: 'personal', name: 'Yusuf Arslan', tone: '#62a0ea', status: 'last seen yesterday' },
  ];

  const THREADS = {
    ines: [
      { who: 'ines', time: '19:02', text: 'Did you see the forecast for the weekend? Sunny on Saturday at last.' },
      { out: true, time: '19:10', text: 'I did! Let us take the early ferry to the island then.' },
      { who: 'ines', time: '19:11', text: 'Deal. I will check the times tomorrow morning.' },
    ],
    rooftop: [
      { who: 'hana', time: '08:15', text: 'The first tomatoes are turning red on the south bed.' },
      { who: 'leo', time: '08:40', text: 'I fixed the drip line by the basil, it leaked all night.' },
    ],
    bookclub: [
      { who: 'vera', time: 'Mon', text: 'Loved the ending. I did not see the lighthouse keeper twist coming.' },
      { who: 'dario', time: 'Mon', text: 'Same. Meeting moves to the café on Elm Street this time.' },
    ],
    dario: [
      { who: 'dario', time: '12:30', text: 'Got your copy of the book, I will bring it on Thursday.' },
      { out: true, time: '12:41', text: 'Thanks, no rush.' },
    ],
    harbor: [
      { channel: true, time: '07:05', text: 'All crossings run on time today. Light swell after 16:00.' },
      { channel: true, time: '11:20', text: 'The 8:40 to Linden Island adds a bike deck from Saturday.' },
    ],
    yusuf: [{ who: 'yusuf', time: 'Sun', text: 'The bike is yours whenever you need it.' }],
  };

  // `seq` orders the list, the latest message first, pinned chats on top.
  CHATS.forEach((c, i) => {
    c.thread = THREADS[c.id];
    c.seq = CHATS.length - i;
    c.unread = c.unread || 0;
  });

  window.IslaParts.tg = { PEOPLE, CHATS };
})();
