// WhatsApp on the desk (Super+W): Isla's WhatsApp panel on the sample chats, a sample's message landing in its chat, replies sent from the banner.
(function () {
  'use strict';

  const { Views } = window.Isla;
  const S = window.IslaSite;
  const chats = S.waChats();
  const delivered = new Set();
  const hm = () => new Date().toTimeString().slice(0, 5);
  const chatIndex = (name) => Math.max(0, chats.findIndex((c) => c.name === name));

  // The panel keeps the desk's one copy of the chats, so a delivered
  // message or a reply is there the next time it opens.
  Views.app_whatsapp = (d) => {
    const v = Views.whatsapp(Object.assign({}, d, { chats, current: d.open ? chatIndex(d.open.chat) : 1 }));
    v.refresh = () => v.openChat(chats.indexOf(v.current));
    v.reveal = (target) => v.openChat(chatIndex(target.chat));
    v.escape = () => v.switcher && (v.closeSwitcher(true), true);
    v.focus = () => {
      const field = v.el.querySelector('.wa-compose input, .wa-compose textarea');
      if (field) field.focus({ preventScroll: true });
    };
    return v;
  };

  // Adds a message to chat `name`, from someone or (out) from you; the chat
  // moves to the top of the list.
  function add(name, msg) {
    const c = chats[chatIndex(name)];
    c.thread = (c.thread || []).concat(Object.assign({ time: hm() }, msg));
    c.time = hm();
    c.preview = (msg.out ? 'You: ' : msg.from ? msg.from + ': ' : '') + msg.text;
    if (!msg.out) c.unread = (c.unread || 0) + 1;
    chats.splice(chats.indexOf(c), 1);
    chats.unshift(c);
  }

  const sample = (id, chat, from, label, text) => ({
    id,
    label,
    notification: { summary: from ? `${from}, ${chat}` : chat, body: text, app: 'whatsapp', when: 'now' },
    target: { chat },
    reply: true,
    chat,
    msg: from ? { from, text } : { text },
  });

  const SAYS = {
    chat: (e) => `Opened ${e.chat.name}.`,
    switcher: (e) => (e.open ? 'Type a name, use the arrow keys, press Enter.' : ''),
    fold: (e) => (e.folded ? 'List folded: the four most recent chats sit in the header. Ctrl+B brings it back.' : 'List back.'),
  };

  window.IslaApps.register({
    id: 'whatsapp',
    view: 'app_whatsapp',
    name: 'WhatsApp',
    icon: 'assets/img/icons/whatsapp.svg',
    keys: ['Super', 'W'],
    hint: 'Your chats inside the island (sample ones). Open a chat, **Ctrl+K** switches by name, **Ctrl+B** folds the list. **Super+W** tucks it away.',
    say: (e) => (SAYS[e.type] ? SAYS[e.type](e) : ''),
    samples: [
      sample('wa-marina', 'Marina', null, 'A WhatsApp message', 'Running 10 min late, start without me'),
      sample('wa-climb', 'Climbing crew', 'Theo', 'A WhatsApp group message', 'Who has the spare harness?'),
    ],
    deliver(s) {
      if (delivered.has(s.id)) return;
      delivered.add(s.id);
      add(s.chat, s.msg);
    },
    reply(s, text) {
      add(s.chat, { text, out: true });
    },
  });
})();
