/*
 * Builds still islands for the artwork exports. Each art page lists its
 * islands as data-isla hosts; this settles every spring and skips the
 * reveal so a headless screenshot catches the resting frame.
 */
(function () {
  'use strict';

  const { Island } = window.Isla;

  const TRACK = { title: 'Let It Happen', artist: 'Tame Impala', tone: '#4a5a2c', pos: 75, len: 467 };
  const TRACK2 = { title: 'Eventually', artist: 'Tame Impala', tone: '#6a2f4f', pos: 12, len: 318 };
  const APPS = [
    { name: 'Google Chrome', comment: 'Web Browser', icon: 'chrome', tone: '#5b9cf5', open: true },
    { name: 'Slack', comment: 'Slack Client for Linux', icon: 'slack', tone: '#36c5f0', open: true },
    { name: 'Zathura', comment: 'Minimalistic document viewer', icon: 'document', tone: '#e6e6e6', open: true },
    { name: 'Spotify', comment: 'Music Player', icon: 'spotify', tone: '#1ed760', open: false },
    { name: 'Sunshine', comment: 'Self hosted game stream host', icon: 'monitor', tone: '#f6a33a', open: false },
    { name: 'Files', comment: 'Access and organize files', icon: 'folder', tone: '#62a0ea', open: false },
  ];
  const NOTE = {
    summary: 'Release channel',
    body: 'The 2.4 build passed on staging. Can someone promote it to production before 18:00?',
    actions: ['Reply', 'Mark as read'],
    icon: 'slack',
    tone: '#36c5f0',
    waiting: 2,
    when: 'now',
  };

  const STATES = {
    compact: () => ['compact', { time: '21:59' }],
    music: () => ['compact', { time: '21:59', music: true, track: TRACK }],
    expanded: () => ['expanded', { time: '22:45', date: 'Sunday, October 4', track: TRACK }],
    volume: () => ['volume', { level: 0.7 }],
    peek: () => ['peek', { track: TRACK2 }],
    notification: () => ['notification', { notification: NOTE }],
    launcher: (q) => ['launcher', { apps: APPS, query: q || '' }],
    spotify: () => ['spotify', { track: TRACK }],
  };

  document.documentElement.classList.add('isla-still');

  document.fonts.ready.then(() => {
    for (const host of document.querySelectorAll('[data-isla]')) {
      const [view, data] = STATES[host.dataset.isla](host.dataset.query);
      const island = new Island(host, { scale: Number(host.dataset.scale || 1) });
      island.define('main', Object.assign({ view }, data));
      island.show('main');
      island.settle();
    }
    document.documentElement.dataset.ready = 'true';
  });
})();
