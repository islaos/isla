// The resting pill: workspaces, status glyphs and the clock, with media sliding in.
(function () {
  'use strict';

  const { Views, h, glyph, rv, art, waveform, workspaceStrip } = window.Isla;
  const { DEFAULT_TRACK } = window.IslaParts;

  // CompactView.qml: workspaces left, status glyphs and a bold clock right,
  // album art and a waveform sliding in while music plays. `minimal` is the
  // resting pill (unpinned, in the shell): only the clock, and the media slots
  // around it. The art is an 18 px chip either way (artSize 18, radius 4).
  Views.compact = (d) => {
    const artSlot = h('span', 'i-slot i-slot-art', art(d.track ? d.track.tone : DEFAULT_TRACK.tone, 18, 4));
    const clock = h('span', 'i-c-clock', d.time || '21:59');
    const waveSlot = h('span', 'i-slot i-slot-wave', waveform());
    let strip = null;
    let row;
    if (d.minimal) {
      row = rv(h('div', 'i-compact i-compact-minimal', [artSlot, clock, waveSlot]), 120, '0.9');
    } else {
      const left = h('span', 'i-c-left', artSlot);
      strip = workspaceStrip({
        items: d.workspaces || [1, 2, 3, 4].map((n) => ({ label: n })),
        active: d.active || 0,
        onPick: d.onPick,
      });
      left.append(strip);
      const status = h('span', 'i-c-status', [
        glyph('wifi'),
        glyph('volume_high'),
        glyph('bluetooth_connect', 'i-accent'),
        glyph('tray', 'i-faint'),
      ]);
      const right = h('span', 'i-c-right', [status, clock, waveSlot]);
      row = rv(h('div', 'i-compact', [left, h('span', 'i-c-middle'), right]), 120, '0.9');
    }
    row.classList.toggle('has-media', !!d.music);
    const view = h('div', 'i-view-inner', row);
    return {
      el: view,
      h: 32,
      w: 'auto',
      radius: 16,
      strip,
      row,
      media: !!d.music,
      setMusic(on) {
        this.media = on;
        row.classList.toggle('has-media', on);
      },
    };
  };
})();
