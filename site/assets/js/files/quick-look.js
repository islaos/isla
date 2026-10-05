// Quick Look: the file shown large over its host, with a player for media.
(function () {
  'use strict';

  const { glyph, h, reduced, waveform } = window.Isla;
  const { K, fmtSize, scene, paper, kindTile, button, keycaps } = window.IslaFiles;

  // files/QuickLook.qml: the file large over its host, one overlay for the
  // Desk, search and the picker. Arrows walk through the host's entries.
  function quickLook(host, opts) {
    let entries = [];
    let index = 0;
    let timer = 0;
    const back = h('div', 'ql-back');
    const card = h('div', 'ql-card');
    card.setAttribute('role', 'dialog');
    card.setAttribute('aria-modal', 'true');
    card.tabIndex = -1;
    back.append(card);
    back.addEventListener('click', (e) => {
      e.stopPropagation();
      if (e.target === back) api.close(true);
    });
    card.addEventListener('keydown', (e) => {
      if (api.handleKey(e)) {
        e.preventDefault();
        e.stopPropagation();
      }
    });

    const stop = () => {
      clearInterval(timer);
      timer = 0;
    };

    // A player for video and audio: plays on open, with its sound on.
    function player(entry, picture) {
      let t = 0;
      let playing = !reduced();
      const total = entry.secs || 24;
      const fill = h('span', 'i-bar-fill');
      const time = h('span', 'ql-time');
      const toggle = button('ql-play', glyph('pause'), 'Pause', () => set(!playing));
      const sound = h('span', 'ql-sound', [glyph('volume_high'), waveform()]);
      const bar = h('div', 'ql-player', [toggle, time, h('span', 'i-bar ql-progress', fill), sound]);
      const paint = () => {
        fill.style.width = (t / total) * 100 + '%';
        time.textContent = `${Math.floor(t / 60)}:${String(Math.floor(t % 60)).padStart(2, '0')} / ${entry.dur}`;
        toggle.firstChild.textContent = playing ? window.Isla.G.pause : window.Isla.G.play;
        toggle.setAttribute('aria-label', playing ? 'Pause' : 'Play');
        sound.classList.toggle('is-quiet', !playing);
      };
      const set = (on) => {
        playing = on;
        stop();
        if (on)
          timer = setInterval(() => {
            t = (t + 0.25) % total;
            paint();
          }, 250);
        paint();
      };
      set(playing);
      return h('div', 'ql-media' + (entry.kind === 'audio' ? ' is-audio' : ''), [picture, bar]);
    }

    function body(entry) {
      const k = entry.kind;
      if (entry.dir) {
        const n = entry.kids ? entry.kids.length : 0;
        return h('div', 'ql-none', [kindTile(entry), h('b', null, entry.name), h('span', null, n + (n === 1 ? ' item' : ' items'))]);
      }
      if (k === 'image') return h('div', 'ql-image', scene(entry.scene));
      if (k === 'video') return player(entry, h('div', 'ql-image is-video', scene(entry.scene)));
      if (k === 'audio') return player(entry, h('div', 'ql-audio', [kindTile(entry), h('b', null, entry.name)]));
      if (k === 'pdf') {
        const pages = h('div', 'ql-pages');
        for (let i = 0; i < Math.min(entry.pages || 1, 6); i++) pages.append(h('div', 'ql-page', [paper('pdf'), h('span', null, 'Page ' + (i + 1))]));
        return pages;
      }
      if (entry.lines) return h('pre', 'ql-text', entry.lines.join('\n'));
      return h('div', 'ql-none', [kindTile(entry), h('b', null, entry.name), h('span', null, 'No preview for this kind of file')]);
    }
    function meta(entry) {
      if (entry.dir) return 'Folder';
      const k = K(entry);
      const bits = [k.label];
      if (entry.pages) bits.push(entry.pages + (entry.pages === 1 ? ' page' : ' pages'));
      if (entry.dims) bits.push(entry.dims);
      if (entry.dur) bits.push(entry.dur);
      bits.push(fmtSize(entry.size));
      return bits.join(', ');
    }
    function render(focus) {
      stop();
      const entry = entries[index];
      const k = K(entry);
      const icon = glyph(k.g, 'ql-kind');
      icon.style.color = k.tint;
      const openLabel = entry.dir ? 'Open folder' : 'Open in ' + k.app;
      const open = button('ql-open', openLabel, null, () => opts.onOpen && opts.onOpen(entry));
      const close = button('ql-close', glyph('close'), 'Close Quick Look', () => api.close(true));
      const arrows = opts.arrows === 'horizontal' ? ['Left', 'Right'] : ['Up', 'Down'];
      card.replaceChildren(
        h('div', 'ql-head', [icon, h('div', 'ql-title', [h('b', null, entry.name), h('span', null, meta(entry))]), open, close]),
        h('div', 'ql-body', body(entry)),
        h('div', 'ql-foot', [keycaps([opts.closeKey || 'Space'], 'Close'), keycaps(arrows, 'Previous or next file')])
      );
      card.setAttribute('aria-label', 'Quick Look, ' + entry.name);
      if (focus) card.focus({ preventScroll: true });
    }

    const api = {
      get isOpen() {
        return back.isConnected;
      },
      open(list, i, focus) {
        entries = list;
        index = Math.max(0, Math.min(i, list.length - 1));
        if (!entries.length) return;
        host.append(back);
        void back.offsetWidth;
        back.classList.add('is-on');
        render(focus !== false);
      },
      move(d) {
        if (!entries.length) return;
        index = (index + d + entries.length) % entries.length;
        render(true);
        if (opts.onMove) opts.onMove(entries[index], index);
      },
      close(focus) {
        if (!back.isConnected) return;
        stop();
        back.classList.remove('is-on');
        back.remove();
        if (opts.onClose) opts.onClose(focus);
      },
      handleKey(e) {
        const k = e.key;
        if (k === 'Escape' || (k === ' ' && !e.shiftKey && opts.closeKey !== 'P') || (opts.closeKey === 'P' && (k === 'p' || k === 'P' || k === ' '))) {
          api.close(true);
          return true;
        }
        if (k === 'ArrowDown' || k === 'ArrowRight') {
          api.move(1);
          return true;
        }
        if (k === 'ArrowUp' || k === 'ArrowLeft') {
          api.move(-1);
          return true;
        }
        if (k === 'Enter') {
          if (opts.onOpen) opts.onOpen(entries[index]);
          return true;
        }
        return false;
      },
    };
    return api;
  }

  Object.assign(window.IslaFiles, { quickLook });
})();
