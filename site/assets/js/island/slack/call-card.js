// The call card (people, Microphone, Camera, Share screen, Leave) and the Call glance's registry entry.
(function () {
  'use strict';

  const { Views, Glances, G, h, rv, appIcon } = window.Isla;
  const { clock, callOf, avatar, glyphButton, callMini } = window.IslaParts.call;

  // LiveHead.qml's state line: "Live, 5:12" in green, or the ended note.
  const subText = (c) =>
    c.state === 'ended' ? 'Ended, ' + c.endedMin + ' min' : 'Live, ' + clock(c.elapsed) + (c.muted ? ', microphone muted' : '');

  // CallControls.qml: what each control says and how it is lit.
  function controlsOf(c) {
    if (c.state === 'ended') return [{ id: 'open', label: 'Open in Slack', icon: 'open', tone: '' }];
    return [
      { id: 'mute', label: c.muted ? 'Muted' : 'Microphone', icon: c.muted ? 'microphone_off' : 'microphone', tone: c.muted ? 'off' : '', on: c.muted },
      { id: 'video', label: 'Camera', icon: c.video ? 'video' : 'video_off', tone: c.video ? 'on' : '', on: c.video },
      { id: 'share', label: c.sharing ? 'Sharing' : 'Share screen', icon: 'monitor_share', tone: c.sharing ? 'on' : '', on: c.sharing },
      { id: 'leave', label: 'Leave', icon: 'phone_hangup', tone: 'danger' },
    ];
  }

  // CallControl.qml: a 52 px round button with its caption under it.
  function control(item, c) {
    const face = glyphButton('i-cc-face', item.icon, item.label, () => c.emit(item.id));
    if (item.on !== undefined) face.setAttribute('aria-pressed', item.on ? 'true' : 'false');
    return h('div', 'i-cc' + (item.tone ? ' is-' + item.tone : ''), [face, h('span', 'i-cc-label', item.label)]);
  }

  // CallPerson.qml: the 48 px picture ringed in the group's color, the
  // first name under it, in ink with a green halo while speaking.
  function person(p) {
    return h('div', 'i-cp' + (p.speaking ? ' is-speaking' : ''), [h('span', 'i-cp-ring', avatar(p, 48)), h('span', 'i-cp-name', p.name)]);
  }

  function head(c, parts) {
    parts.sub = h('span', 'i-ch-sub' + (c.state === 'ended' ? ' is-dim' : ''), subText(c));
    const fold = glyphButton('i-ch-fold', 'chevron_up', 'Close', () => c.emit('fold'));
    return h('div', 'i-ch', [appIcon('slack', 40), h('div', 'i-ch-text', [h('b', null, 'Huddle in ' + c.where), parts.sub]), fold]);
  }

  // CallCard.qml: 420 wide, radius 34, padding 14 12 12, gap 10. `d` as
  // the row's; `update(d)` moves the clock and relights the controls in
  // place, so the pressed control keeps the focus.
  Views.card_call = (d) => {
    const c = callOf(d);
    const parts = {};
    const people = h('div', 'i-cpeople', c.people.slice(0, 4).map(person));
    const controls = h('div', 'i-ccontrols');
    const paint = (n) => {
      const items = controlsOf(n);
      const old = Array.from(controls.children);
      if (old.length !== items.length) controls.replaceChildren(...items.map((item) => control(item, n)));
      else
        items.forEach((item, i) => {
          const face = old[i].firstChild;
          old[i].className = 'i-cc' + (item.tone ? ' is-' + item.tone : '');
          face.firstChild.textContent = G[item.icon];
          face.setAttribute('aria-label', item.label);
          face.title = item.label;
          if (item.on !== undefined) face.setAttribute('aria-pressed', item.on ? 'true' : 'false');
          old[i].lastChild.textContent = item.label;
        });
    };
    paint(c);
    const card = h('div', 'i-call-card', [rv(head(c, parts), 60), rv(people, 100, '0.97'), rv(controls, 140, '0.97')]);
    return {
      el: h('div', 'i-view-inner', card),
      w: 420,
      radius: 34,
      update(next) {
        const n = callOf(next);
        parts.sub.textContent = subText(n);
        paint(n);
      },
    };
  };

  // CallGlance.qml: the huddle at the front of the carousel (live rank
  // 30). Quick actions as the shell's: Mute microphone (keeps the card),
  // Leave call, Open in Slack; Answer, Decline and Message while ringing.
  Glances.call = {
    label: 'Call',
    icon: 'phone',
    row: 'glance_call',
    card: 'card_call',
    mini: callMini,
    actions(d) {
      const c = callOf(d);
      const open = { icon: 'open', label: 'Open in Slack', run: () => c.emit('open') };
      if (c.state === 'ringing')
        return [
          { icon: 'phone', label: 'Answer', run: () => c.emit('answer') },
          { icon: 'phone_hangup', label: 'Decline', run: () => c.emit('decline') },
          { icon: 'reply', label: 'Message', run: () => c.emit('message') },
        ];
      if (c.state === 'ended') return [open];
      return [
        { icon: c.muted ? 'microphone_off' : 'microphone', label: c.muted ? 'Unmute microphone' : 'Mute microphone', run: () => c.emit('mute') },
        { icon: 'phone_hangup', label: 'Leave call', run: () => c.emit('leave') },
        open,
      ];
    },
  };
})();
