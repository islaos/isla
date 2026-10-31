// Discord's store: what is open, unread counts, the voice connection, and the helpers the view, the samples and the replies share.
(function () {
  'use strict';

  const dc = window.IslaParts.dc;
  const { PEOPLE, SERVERS, DMS, THREADS } = dc;

  const state = {
    server: 'tidepool',
    open: { tidepool: 'general', synth: 'patches', home: 'mira' },
    // Unread messages and mentions by thread key.
    unread: { 'tidepool/announcements': { n: 1, at: 0 }, 'synth/gear-swap': { n: 1, at: 0 } },
    voice: null,
    muted: false,
    deafened: false,
    members: true,
    delivered: {},
  };

  const key = (server, channel) => server + '/' + channel;
  const server = (id) => SERVERS.find((s) => s.id === id);
  const dm = (id) => DMS.find((c) => c.id === id);
  const dmName = (c) => c.name || PEOPLE[c.who[0]].name;
  const thread = (k) => THREADS[k] || (THREADS[k] = []);

  // Unread messages and mentions on a server (home: in direct messages).
  function count(serverId) {
    let n = 0;
    let at = 0;
    for (const [k, u] of Object.entries(state.unread)) {
      if (!k.startsWith(serverId + '/')) continue;
      n += u.n;
      at += u.at;
    }
    return { n, at: serverId === 'home' ? n : at };
  }

  function add(k, msg, unread) {
    thread(k).push(msg);
    const [s, c] = k.split('/');
    if (!unread || (state.server === s && state.open[s] === c)) return;
    const u = state.unread[k] || (state.unread[k] = { n: 0, at: 0 });
    u.n += 1;
    if (msg.mention || s === 'home') u.at += 1;
  }

  // Opens a channel or a direct message; a server alone opens its last.
  function open(serverId, channel) {
    state.server = serverId;
    if (channel) state.open[serverId] = channel;
    delete state.unread[key(serverId, state.open[serverId])];
  }

  Object.assign(dc, { state, key, server, dm, dmName, thread, count, add, open });
})();
