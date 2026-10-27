// Explorer demos: Spotify with the sample song and its lyrics in time, and WhatsApp with sample chats and Ctrl+K.
(function () {
  'use strict';

  const S = window.IslaSite;
  const X = window.IslaExplorer;
  const { songClock } = window.IslaParts;
  const grow = X.grow;
  const SONG = S.SAMPLE.song;
  const NEXT = S.TRACKS.eventually;

  // The player and its Lyrics view on one clock; Next moves to a second
  // sample track (no synced lyrics), Previous back to the start.
  function spotify(ctx) {
    const isl = ctx.island;
    const clock = songClock(SONG);
    let first = true;
    let t2 = NEXT.pos;
    const now = () => (first ? clock.t : t2);
    const sync = () => {
      const v = isl.views[isl.current];
      if (v && v.update) v.update(now());
    };
    const toggle = () => {
      const on = clock.toggle();
      ['x-sp', 'x-sp-ly'].forEach((n) => isl.views[n] && isl.views[n].setPlaying(on));
      ctx.say(on ? 'Playing.' : 'Paused.');
    };
    const base = () => ({ interactive: true, playing: clock.playing, onToggle: toggle, onNext: next, onPrevious: previous });
    const c = {
      player() {
        grow(ctx, 'x-sp', Object.assign(first ? { song: SONG, clock, onLyrics: c.lyrics } : { track: NEXT }, base(), { view: 'spotify' }));
        sync();
      },
      lyrics() {
        grow(ctx, 'x-sp-ly', Object.assign({ view: 'spotify_lyrics', song: SONG, clock, onBack: c.player, onSeek: (t) => (clock.seek(t), sync()) }, base()));
        ctx.say('The lyrics keep time with the song. Click a line to jump there; Esc goes back.');
      },
      // The song moves on four times a second while it plays.
      run: () =>
        ctx.every(() => {
          if (!clock.playing) return;
          if (first) clock.advance(0.25);
          else t2 = (t2 + 0.25) % NEXT.len;
          sync();
        }, 250),
    };
    function next() {
      first = false;
      t2 = 0;
      c.player();
      ctx.say(`Next: **${NEXT.title}**. Previous goes back.`);
    }
    function previous() {
      if (first) clock.seek(clock.from);
      first = true;
      c.player();
    }
    return c;
  }
  const sp = (ctx) => ctx.sp || (ctx.sp = spotify(ctx));

  X.view(
    'spotify',
    (ctx) => {
      const c = sp(ctx);
      c.player();
      c.run();
      ctx.say('A sample song. **Play**, **Pause**, **Next**, or the microphone for its lyrics.');
      return { escape: () => ctx.island.current === 'x-sp-ly' && (c.player(), true) };
    },
    {
      watch: [
        (ctx) => {
          sp(ctx).player();
          if (!ctx.reduced()) sp(ctx).run();
          ctx.say('Spotify grows out of the pill, its lyrics under the song.');
          return 2600;
        },
        (ctx) => (sp(ctx).lyrics(), 3000),
      ],
    }
  );

  // WhatsApp's panel on sample chats: open one, or Ctrl+K to switch by name.
  const SAYS = {
    chat: (e) => `Opened ${e.chat.name}.`,
    switcher: (e) => (e.open ? 'Type a name, use the arrow keys, press Enter.' : 'Open a chat, or press **Ctrl+K** again.'),
    fold: (e) => (e.folded ? 'List folded. The four most recent chats sit in the header.' : 'List back.'),
  };
  const whatsapp = (ctx) =>
    (ctx.wa = grow(ctx, 'x-wa', {
      view: 'whatsapp',
      chats: S.waChats(),
      current: 1,
      onEvent: (e) => SAYS[e.type] && SAYS[e.type](e) && ctx.say(SAYS[e.type](e)),
    }));

  X.view(
    'whatsapp',
    (ctx) => {
      const wa = whatsapp(ctx);
      ctx.say('Sample chats, not real ones. Open one, or press **Ctrl+K** to switch by name.');
      ctx.on(document, 'keydown', (e) => {
        if (!(e.ctrlKey || e.metaKey) || e.key.toLowerCase() !== 'k' || wa.el.contains(e.target)) return;
        e.preventDefault();
        wa.openSwitcher(true);
      });
      return { escape: () => wa.switcher && (wa.closeSwitcher(true), true) };
    },
    {
      watch: [
        (ctx) => (whatsapp(ctx), ctx.say('WhatsApp, inside the island.'), 2000),
        (ctx) => (ctx.wa.openChat(0), 1800),
        (ctx) => (ctx.wa.openSwitcher(false), ctx.say('**Ctrl+K** switches chats by name.'), 2400),
      ],
    }
  );
})();
