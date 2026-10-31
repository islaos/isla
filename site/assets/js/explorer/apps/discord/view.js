// The Discord panel the pill grows into (Super+G): Discord's web app as Isla restyles it, with servers, channels, DMs and voice.
(function () {
  'use strict';

  const { Views, h } = window.Isla;
  const { frame, clock, keepFocus } = window.IslaParts.webPage;
  const dc = window.IslaParts.dc;

  // The member list shows in channels and group messages, when it is on.
  const showsMembers = (cur) => dc.state.members && !(cur.home && !cur.dm.name);

  // Actions on the store, each redrawing the page.
  function actions(ctx, render) {
    const { state } = dc;
    return {
      openServer(id) {
        dc.open(id);
        render();
      },
      openChannel(server, channel) {
        dc.open(server, channel);
        render();
      },
      joinVoice(server, channel) {
        state.voice = { server, channel };
        render();
      },
      leaveVoice() {
        state.voice = null;
        render();
      },
      toggleMute() {
        state.muted = !state.muted;
        render();
      },
      toggleDeafen() {
        state.deafened = !state.deafened;
        state.muted = state.deafened || state.muted;
        render();
      },
      toggleMembers() {
        state.members = !state.members;
        render();
      },
      send(text) {
        dc.add(dc.current().key, { who: 'sam', time: 'Today at ' + clock(), text, fresh: true });
        render();
      },
    };
  }

  // apps/discord/DiscordView.qml: 1100 by 720 on a 1440p monitor (radius
  // 28), the page inset 10 (4 at the top), restyled by apps/discord/web/css:
  // the frame, the rail and the chat on the sheet, the channel list and the
  // member list as raised cards (radius 22, 6 px gap), the accent for
  // Discord's blurple. Ctrl+= / Ctrl+- / Ctrl+0 zoom it.
  Views.discord = (d) => {
    const ctx = { api: null };
    const slots = { rail: h('nav'), side: h('aside'), head: h('header'), list: h('div', 'dc-msgs'), members: h('aside') };
    const compose = dc.composer(ctx);
    const main = h('section', 'dc-main', [slots.head, slots.list, compose.el]);
    const page = h('div', 'dc-page', [slots.rail, slots.side, main, slots.members]);
    page.setAttribute('role', 'application');
    page.setAttribute('aria-label', 'Discord');

    const swap = (name, node) => {
      slots[name].replaceWith(node);
      slots[name] = node;
    };
    const draw = () => {
      const cur = dc.current();
      swap('rail', dc.rail(ctx));
      swap('side', dc.sidebar(ctx));
      swap('head', dc.header(ctx, cur));
      slots.list.replaceChildren(...dc.messages(cur));
      swap('members', showsMembers(cur) ? dc.members(cur) : h('aside', 'dc-members is-hidden'));
      compose.input.placeholder = 'Message ' + cur.label;
      compose.input.setAttribute('aria-label', 'Message ' + cur.label);
      slots.list.scrollTop = slots.list.scrollHeight;
    };
    const render = () => keepFocus(page, draw);
    ctx.api = actions(ctx, render);

    const view = frame([1100, 720], page, 'i-dc');
    // Lands on a sample's thread: { server, channel }.
    view.reveal = (target) => {
      if (target) dc.open(target.server, target.channel);
      render();
      compose.input.focus({ preventScroll: true });
    };
    view.refresh = () => render();
    if (d.open) dc.open(d.open.server, d.open.channel);
    else dc.open(dc.state.server);
    render();
    return view;
  };
})();
