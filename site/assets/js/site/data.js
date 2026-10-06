// Sample data for the demos: tracks, apps, notifications and chats.
// Plain literals at the top level, data rather than code; appList() and
// waChats() hand out fresh copies, since the demos change what they get.
'use strict';

Object.assign(window.IslaSite, {
  // Invented songs and bands, like everything in the samples.
  TRACKS: {
    happen: { title: 'Slow Current', artist: 'Marrow Bay', tone: '#4a5a2c', pos: 75, len: 287 },
    eventually: { title: 'Paper Lanterns', artist: 'Marrow Bay', tone: '#6a2f4f', pos: 12, len: 218 },
  },

  // Placeholder apps. `ws` is the workspace an open app lives on.
  APPS: [
    { name: 'Google Chrome', comment: 'Web Browser', icon: 'chrome', tone: '#5b9cf5', open: true, ws: 0 },
    { name: 'Slack', comment: 'Slack Client for Linux', icon: 'slack', tone: '#36c5f0', open: true, ws: 1 },
    { name: 'Zathura', comment: 'Minimalistic document viewer', icon: 'document', tone: '#e6e6e6', open: true, ws: 2 },
    { name: 'Spotify', comment: 'Music Player', icon: 'spotify', tone: '#1ed760', open: false },
    { name: 'Files', comment: 'Browse, search and print files', icon: 'folder', tone: '#62a0ea', open: false },
    { name: 'btop++', comment: 'System Monitor', icon: 'chart', tone: '#ef5350', open: false },
    { name: 'GTK Settings', comment: 'Adjust Look and Feel', icon: 'palette', tone: '#c061cb', open: false },
    { name: 'Sunshine', comment: 'Self hosted game stream host', icon: 'monitor', tone: '#f6a33a', open: false },
    { name: 'Terminal', comment: 'Use the command line', icon: 'console', tone: '#d0d0d0', open: false },
  ],

  NOTES: [
    {
      summary: 'Release channel',
      body: 'The 2.4 build passed on staging. Can someone promote it to production before 18:00?',
      actions: ['Reply', 'Mark as read'],
      icon: 'slack',
      tone: '#36c5f0',
    },
    {
      summary: 'Design review in 10 minutes',
      body: 'Room 3, or join the call from the invite.',
      actions: ['Join call', 'Snooze'],
      icon: 'calendar',
      tone: '#62a0ea',
    },
    {
      summary: 'Rebuild finished',
      body: 'nixos-rebuild switched to generation 412 in 48 seconds.',
      actions: ['Show log', 'Dismiss'],
      icon: 'snowflake',
      tone: '#7eb6ff',
    },
  ],

  // Sample chats. Nobody here is real.
  CHATS: [
    {
      name: 'Climbing crew',
      initials: 'CC',
      tone: '#2f6150',
      time: '21:42',
      preview: 'Lia: Thursday at 7 works for me',
      unread: 3,
      sub: 'Lia, Marina, Theo, You',
      thread: [
        { from: 'Theo', text: 'Who is in for Thursday?', time: '21:12' },
        { from: 'Marina', text: 'Me, I booked the lead wall', time: '21:30' },
        { text: 'In. I will bring the rope', time: '21:35', out: true },
        { from: 'Lia', text: 'Thursday at 7 works for me', time: '21:42' },
      ],
    },
    {
      name: 'Marina',
      initials: 'M',
      tone: '#355f80',
      time: '21:40',
      preview: 'You: Bring the rope, I have the quickdraws',
      sub: 'online',
      thread: [
        { text: 'Are we still on for Thursday?', time: '21:31' },
        { text: 'Yes! Straight after work', time: '21:33', out: true },
        { text: 'I booked the lead wall for 7', time: '21:36' },
        { text: 'Lia and Theo are coming too', time: '21:36' },
        { text: 'Perfect', time: '21:39', out: true },
        { text: 'Bring the rope, I have the quickdraws', time: '21:40', out: true },
      ],
    },
    {
      name: 'Book club',
      initials: 'BC',
      tone: '#6e5233',
      time: '20:15',
      preview: 'Caio: Next one is Piranesi',
      unread: 1,
      sub: 'Ana, Caio, Marina, You',
      thread: [
        { from: 'Ana', text: 'Finished it on the bus, that ending', time: '19:58' },
        { text: 'Still two chapters to go, no spoilers', time: '20:02', out: true },
        { from: 'Caio', text: 'Next one is Piranesi', time: '20:15' },
      ],
    },
    {
      name: 'Flat 4B',
      initials: '4B',
      tone: '#54467a',
      time: '18:03',
      preview: 'Rafa: The water is back on',
      unread: 5,
      muted: true,
      sub: 'Joana, Rafa, You',
      thread: [
        { from: 'Joana', text: 'No water again?', time: '17:20' },
        { text: 'Same here, I called the building', time: '17:26', out: true },
        { from: 'Rafa', text: 'The water is back on', time: '18:03' },
      ],
    },
    {
      name: 'Theo',
      initials: 'T',
      tone: '#6b3f55',
      time: 'Yesterday',
      preview: 'Thanks for the map',
      sub: 'last seen today at 19:20',
      thread: [
        { text: 'Here is the map to the crag', time: '18:44', out: true },
        { text: 'Thanks for the map', time: '18:51' },
      ],
    },
    {
      name: 'Design crit',
      initials: 'DC',
      tone: '#455a32',
      time: 'Yesterday',
      preview: 'Ana: Moved to Friday, same room',
      sub: 'Ana, Caio, You',
      thread: [
        { from: 'Caio', text: 'Can we move the review?', time: '15:02' },
        { from: 'Ana', text: 'Moved to Friday, same room', time: '15:10' },
      ],
    },
  ],
});
window.IslaSite.appList = () => structuredClone(window.IslaSite.APPS);
window.IslaSite.waChats = () => structuredClone(window.IslaSite.CHATS);
