// The Capture stage: the bar over the frozen screen, a shot by drag or click, a color, and a recording with system audio.
(function () {
  'use strict';

  const { reduced } = window.Isla;
  const { $, $$, now, stageIsland, stages, onceVisible, capture: parts } = window.IslaSite;
  const LINES = parts.LINES;
  const { island, stage, fit } = stageIsland('isla-shot', 640);
  const freeze = $('#freeze');
  const box = $('#freeze-box');
  const flash = $('#flash');
  const take = $('#shot-take');
  const status = $('#shot-status');
  const desk = $('.desk', stage);
  // Each state gets the largest scale its own width allows, so the bar
  // shrinks on a phone and the resting pill does not.
  island.opts.fit = (w) => Math.min(1, (stage.clientWidth - 16) / (w + 18));
  stages.push(() => island.refitScale());
  island.define('compact', { minimal: true, time: now() });
  const bar = island.define('capture', { on: (kind, value) => onBar(kind, value) });
  const rec = island.define('recording', { onStop: () => stopRecording() });
  island.show('compact');
  fit();
  let armed = false;
  let drag = null;
  let dismiss = 0;
  let held = false;
  let ticking = 0;

  const say = (text) => (status.textContent = text);
  const local = (e) => {
    const r = stage.getBoundingClientRect();
    return { x: Math.max(0, Math.min(r.width, e.clientX - r.left)), y: Math.max(0, Math.min(r.height, e.clientY - r.top)) };
  };
  const draw = (rect, isWindow) => {
    freeze.classList.add('has-box');
    box.classList.toggle('is-window', !!isWindow);
    Object.assign(box.style, { left: rect.x + 'px', top: rect.y + 'px', width: rect.w + 'px', height: rect.h + 'px' });
  };
  const arm = () => {
    clearTimeout(dismiss);
    armed = true;
    bar.setMode('screenshot');
    bar.setTarget('area');
    island.show('capture');
    freeze.classList.add('is-on');
    freeze.classList.remove('has-box');
    say('Area is armed: drag across the screen, or click a window. Esc closes.');
  };
  const disarm = () => {
    armed = false;
    drag = null;
    freeze.classList.remove('is-on', 'has-box');
  };
  // Shows a transient state, then the resting pill after `ms` unless the
  // pointer or the keyboard is on the island.
  const linger = (ms) => {
    clearTimeout(dismiss);
    const tick = () => {
      if (held) dismiss = setTimeout(tick, 1000);
      else island.show('compact');
    };
    dismiss = setTimeout(tick, ms);
  };
  const notify = (notification, onAction) => {
    island.define('notification', { notification, interactive: true, onAction });
    setTimeout(() => island.show('notification'), reduced() ? 0 : 160);
    linger(7000);
  };
  const onAction = (label) => {
    clearTimeout(dismiss);
    island.show('compact');
    say(LINES[label] || '');
    take.focus({ preventScroll: true });
  };
  const capture = (rect, what) => {
    disarm();
    flash.classList.remove('is-on');
    void flash.offsetWidth;
    flash.classList.add('is-on');
    notify(
      {
        summary: 'Screenshot captured',
        body: 'Copied, and saved to Pictures/Screenshots',
        actions: ['Edit', 'Folder'],
        picture: parts.thumbnail(desk, stage, rect),
        when: 'now',
      },
      onAction
    );
    say(`Took ${what}. It is on the clipboard and in Pictures/Screenshots.`);
  };
  const whole = () => ({ x: 0, y: 0, w: stage.clientWidth, h: stage.clientHeight });

  // A recording: the bar tucks in and the pill keeps the time until Stop.
  let seconds = 0;
  const startRecording = () => {
    disarm();
    seconds = 0;
    rec.setTime(0);
    island.show('recording');
    say('Recording the monitor with system audio. The pill keeps the time; Stop ends it.');
    clearInterval(ticking);
    ticking = setInterval(() => rec.setTime(++seconds), 1000);
  };
  const stopRecording = () => {
    clearInterval(ticking);
    ticking = 0;
    notify(
      {
        summary: 'Recording saved',
        body: `${Math.max(1, seconds)} s, with system audio, in Videos/Isla`,
        actions: ['Show in Files', 'Copy path'],
        icon: 'record_circle',
        when: 'now',
      },
      onAction
    );
    say('Saved to Videos/Isla. Super+Shift+R starts the next one with the same sound.');
  };
  // Nobody watches a stage scrolled away: the demo recording ends there.
  new IntersectionObserver(([entry]) => {
    if (!entry.isIntersecting && ticking) stopRecording();
  }).observe(stage);
  const pickColor = () => {
    disarm();
    island.define('picked', { hex: '#2B82D9' });
    island.show('picked');
    linger(5000);
    say('Picked under a zoom lens on the frozen screen. The hex is on the clipboard; rgb and hsl are a click away.');
  };

  function onBar(kind, value) {
    if (kind === 'close') {
      disarm();
      island.show('compact');
      return say('Closed. Nothing was taken.');
    }
    if (kind === 'mode') {
      bar.setMode(value);
      bar.setTarget(value === 'record' ? 'monitor' : 'area');
      freeze.classList.remove('has-box');
      return say(value === 'record' ? LINES.record : LINES.area);
    }
    if (kind === 'target') {
      if (value === 'monitor' && bar.mode === 'screenshot') return capture(whole(), 'the whole monitor');
      bar.setTarget(value);
      return say(LINES[value]);
    }
    if (kind === 'tool') return value === 'color' ? pickColor() : say(LINES[value]);
    if (kind === 'audio' || kind === 'options') return say(LINES[kind]);
    if (kind === 'record') startRecording();
  }

  const windowAt = (p) => {
    const r = stage.getBoundingClientRect();
    for (const w of $$('.win', desk).reverse()) {
      const b = w.getBoundingClientRect();
      const rect = { x: b.left - r.left, y: b.top - r.top, w: b.width, h: b.height };
      if (p.x >= rect.x && p.x <= rect.x + rect.w && p.y >= rect.y && p.y <= rect.y + rect.h) return rect;
    }
    return null;
  };
  // The scripted run: a drag across the right-hand windows.
  const demo = () => {
    arm();
    const W = stage.clientWidth, H = stage.clientHeight;
    const from = { x: W * 0.53, y: H * 0.26 }, to = { x: W * 0.96, y: H * 0.62 };
    const t0 = performance.now() + 700;
    const step = (t) => {
      if (!armed) return;
      const p = Math.max(0, Math.min(1, (t - t0) / 800));
      const e = 1 - Math.pow(1 - p, 3);
      const rect = { x: from.x, y: from.y, w: (to.x - from.x) * e, h: (to.y - from.y) * e };
      if (p > 0) draw(rect);
      if (p < 1) requestAnimationFrame(step);
      else setTimeout(() => armed && capture(rect, 'a region'), 250);
    };
    requestAnimationFrame(step);
  };

  freeze.addEventListener('pointerdown', (e) => {
    if (!armed || bar.mode === 'record') return;
    freeze.setPointerCapture(e.pointerId);
    drag = { start: local(e), rect: null };
  });
  freeze.addEventListener('pointermove', (e) => {
    if (!drag) return;
    const p = local(e);
    const s = drag.start;
    drag.rect = { x: Math.min(s.x, p.x), y: Math.min(s.y, p.y), w: Math.abs(p.x - s.x), h: Math.abs(p.y - s.y) };
    if (drag.rect.w > 4 || drag.rect.h > 4) draw(drag.rect);
  });
  freeze.addEventListener('pointerup', (e) => {
    if (!drag) return;
    const rect = drag.rect;
    const p = local(e);
    drag = null;
    if (rect && rect.w > 8 && rect.h > 8) return capture(rect, 'a region');
    const win = windowAt(p);
    if (win) {
      draw(win, true);
      setTimeout(() => capture(win, 'a window'), reduced() ? 0 : 180);
    } else capture(whole(), 'the whole screen');
  });
  take.addEventListener('click', (e) => {
    // From the keyboard there is no pointer to drag with: play the drag.
    if (e.detail === 0) demo();
    else arm();
  });
  document.addEventListener('keydown', (e) => {
    if (e.key === 'Escape' && armed) {
      disarm();
      island.show('compact');
      say('Closed. Nothing was saved.');
    }
  });
  island.body.addEventListener('pointerenter', () => (held = true));
  island.body.addEventListener('pointerleave', () => (held = false));
  island.body.addEventListener('focusin', () => (held = true));
  island.body.addEventListener('focusout', () => (held = false));
  onceVisible(stage, () => (reduced() ? null : demo()));
})();
