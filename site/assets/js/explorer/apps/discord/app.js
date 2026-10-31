// Registers Discord with the explorer's apps: its key, and a DM, a mention and a group message to send as notifications.
(function () {
  'use strict';

  const dc = window.IslaParts.dc;
  const { clock } = window.IslaParts.webPage;

  // Discord's web notifications: the sender as the title, the channel and
  // server after it for a server message.
  const SAMPLES = [
    {
      id: 'discord-dm',
      label: 'A Discord DM',
      who: 'mira',
      text: 'Are you still up for the playtest tonight? I saved you a spot in the Lounge.',
      summary: 'Mira Vance',
      target: { server: 'home', channel: 'mira' },
    },
    {
      id: 'discord-mention',
      label: 'A mention in a Discord server',
      who: 'kenji',
      mention: true,
      text: 'the jump buffer fix works, but the ledge grab still eats inputs on level 3. Can you check it on build 0.14?',
      summary: 'Kenji Ward (#playtest-bugs, Tidepool Studio)',
      target: { server: 'tidepool', channel: 'playtest-bugs' },
    },
    {
      id: 'discord-group',
      label: 'A Discord group message',
      who: 'ola',
      text: 'Who is bringing the patch cables on Saturday? I only have six left.',
      summary: 'Ola Brandt (Saturday swap)',
      target: { server: 'home', channel: 'synth-swap' },
    },
  ];

  window.IslaApps.register({
    id: 'discord',
    name: 'Discord',
    icon: 'assets/img/icons/discord.svg',
    keys: ['Super', 'G'],
    samples: SAMPLES.map((s) => ({
      id: s.id,
      label: s.label,
      notification: { app: 'discord', summary: s.summary, body: (s.mention ? '@Sam Rivera ' : '') + s.text, when: 'now', actions: ['Mark as read', 'Reply'] },
      target: s.target,
      reply: true,
    })),
    deliver(sample) {
      const s = SAMPLES.find((x) => x.id === sample.id);
      if (!s || dc.state.delivered[s.id]) return;
      dc.state.delivered[s.id] = true;
      dc.add(dc.key(s.target.server, s.target.channel), { who: s.who, time: 'Today at ' + clock(), text: s.text, mention: !!s.mention, fresh: true }, true);
    },
    reply(sample, text) {
      const t = sample.target;
      dc.add(dc.key(t.server, t.channel), { who: 'sam', time: 'Today at ' + clock(), text, fresh: true });
      delete dc.state.unread[dc.key(t.server, t.channel)];
    },
    // The banner's Mark as read: the thread counts as read, nothing opens.
    act(sample, label) {
      if (label !== 'Mark as read') return false;
      delete dc.state.unread[dc.key(sample.target.server, sample.target.channel)];
      return true;
    },
  });
})();
