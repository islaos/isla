// Discord's invented people, servers and direct messages, the start of the shared IslaParts.dc.
(function () {
  'use strict';

  // Nobody here is real. Sam Rivera is the visitor, as in the Slack view.
  const PEOPLE = {
    sam: { name: 'Sam Rivera', tone: '#8a7cf0', status: 'online' },
    mira: { name: 'Mira Vance', tone: '#c061cb', status: 'online', role: '#e5a50a' },
    kenji: { name: 'Kenji Ward', tone: '#3a9a7a', status: 'online', role: '#62a0ea' },
    ola: { name: 'Ola Brandt', tone: '#e66a50', status: 'idle' },
    june: { name: 'June Okoro', tone: '#62a0ea', status: 'online', role: '#57b88a' },
    rafa: { name: 'Rafa Quintero', tone: '#b5835a', status: 'dnd', role: '#62a0ea' },
    tess: { name: 'Tess Lindqvist', tone: '#d86f9a', status: 'offline' },
  };

  // Each server: its channels in categories, its voice channels (who is
  // in them) and its members. `home` holds the direct messages.
  const SERVERS = [
    {
      id: 'tidepool',
      name: 'Tidepool Studio',
      tone: '#3f8f9a',
      text: ['announcements', 'general', 'art-feedback', 'playtest-bugs'],
      topics: {
        announcements: 'Builds, dates and the roadmap',
        general: 'Anything about the game, or not',
        'art-feedback': 'Post a frame, get notes',
        'playtest-bugs': 'One bug a message, with the build number',
      },
      voice: [
        { id: 'lounge', name: 'Lounge', in: ['mira', 'kenji'] },
        { id: 'playtest-room', name: 'Playtest room', in: [] },
      ],
      members: ['mira', 'kenji', 'june', 'rafa', 'sam', 'tess'],
    },
    {
      id: 'synth',
      name: 'Patch Cable Club',
      tone: '#c06b3e',
      text: ['welcome', 'patches', 'gear-swap'],
      topics: { welcome: 'Say hi and what you play', patches: 'Share a patch and how it sounds', 'gear-swap': 'Lend, trade, sell' },
      voice: [{ id: 'jam', name: 'Jam room', in: ['ola'] }],
      members: ['ola', 'june', 'sam', 'tess'],
    },
  ];

  const DMS = [
    { id: 'mira', who: ['mira'] },
    { id: 'synth-swap', name: 'Saturday swap', who: ['ola', 'june', 'mira'] },
    { id: 'kenji', who: ['kenji'] },
    { id: 'tess', who: ['tess'] },
  ];

  window.IslaParts.dc = { PEOPLE, SERVERS, DMS };
})();
