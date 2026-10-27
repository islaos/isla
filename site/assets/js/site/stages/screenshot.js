// The screenshot stage: freeze the screen, drag a region or click a window.
(function () {
  'use strict';

  const { reduced } = window.Isla;
  const { $, $$, now, stageIsland, onceVisible } = window.IslaSite;
  const { island, stage, fit } = stageIsland('isla-shot', 440);
  const freeze = $('#freeze');
  const box = $('#freeze-box');
  const flash = $('#flash');
  const take = $('#shot-take');
  const status = $('#shot-status');
  const desk = $('.desk', stage);
  island.define('compact', { minimal: true, time: now() });
  island.show('compact');
  fit();
  let armed = false;
  let drag = null;
  let dismiss = 0;
  let held = false;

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
    island.show('compact');
    freeze.classList.add('is-on');
    freeze.classList.remove('has-box');
    status.textContent = 'Frozen. Drag across the screen, or click a window. Esc cancels.';
  };
  const disarm = () => {
    armed = false;
    drag = null;
    freeze.classList.remove('is-on', 'has-box');
  };
  // The thumbnail: a copy of the desk, scaled so the picked region covers
  // the 48 px picture.
  const thumbnail = (rect) => {
    const pic = 48;
    const k = Math.max(pic / rect.w, pic / rect.h);
    const copy = desk.cloneNode(true);
    copy.className = 'thumb';
    copy.style.width = stage.clientWidth + 'px';
    copy.style.height = stage.clientHeight + 'px';
    const tx = -rect.x * k + (pic - rect.w * k) / 2;
    const ty = -rect.y * k + (pic - rect.h * k) / 2;
    copy.style.transform = `translate(${tx}px, ${ty}px) scale(${k})`;
    return copy;
  };
  const onAction = (label) => {
    clearTimeout(dismiss);
    island.show('compact');
    status.textContent =
      label === 'Edit'
        ? 'Edit opens the shot in Isla, to draw on it, crop and pixelate it.'
        : 'Folder opens Pictures/Screenshots in the file manager.';
    take.focus({ preventScroll: true });
  };
  const capture = (rect, what) => {
    disarm();
    flash.classList.remove('is-on');
    void flash.offsetWidth;
    flash.classList.add('is-on');
    island.define('notification', {
      notification: {
        summary: 'Screenshot captured',
        body: 'Copied, and saved to Pictures/Screenshots',
        actions: ['Edit', 'Folder'],
        picture: thumbnail(rect),
        when: 'now',
      },
      interactive: true,
      onAction,
    });
    setTimeout(() => island.show('notification'), reduced() ? 0 : 160);
    status.textContent = `Took ${what}. It is on the clipboard and in Pictures/Screenshots.`;
    const tick = () => {
      if (held) {
        dismiss = setTimeout(tick, 1000);
        return;
      }
      island.show('compact');
    };
    clearTimeout(dismiss);
    dismiss = setTimeout(tick, 7000);
  };
  const windowAt = (p) => {
    const r = stage.getBoundingClientRect();
    const wins = $$('.win', desk).reverse();
    for (const w of wins) {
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
    const from = { x: W * 0.53, y: H * 0.18 }, to = { x: W * 0.96, y: H * 0.6 };
    const t0 = performance.now();
    const step = (t) => {
      if (!armed) return;
      const p = Math.min(1, (t - t0) / 800);
      const e = 1 - Math.pow(1 - p, 3);
      const rect = { x: from.x, y: from.y, w: (to.x - from.x) * e, h: (to.y - from.y) * e };
      draw(rect);
      if (p < 1) requestAnimationFrame(step);
      else setTimeout(() => armed && capture(rect, 'a region'), 250);
    };
    setTimeout(() => requestAnimationFrame(step), 500);
  };

  freeze.addEventListener('pointerdown', (e) => {
    if (!armed) return;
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
    } else capture({ x: 0, y: 0, w: stage.clientWidth, h: stage.clientHeight }, 'the whole screen');
  });
  take.addEventListener('click', (e) => {
    // From the keyboard there is no pointer to drag with: play the drag.
    if (e.detail === 0) demo();
    else arm();
  });
  document.addEventListener('keydown', (e) => {
    if (e.key === 'Escape' && armed) {
      disarm();
      status.textContent = 'Cancelled. Nothing was saved.';
    }
  });
  island.body.addEventListener('pointerenter', () => (held = true));
  island.body.addEventListener('pointerleave', () => (held = false));
  island.body.addEventListener('focusin', () => (held = true));
  island.body.addEventListener('focusout', () => (held = false));
  onceVisible(stage, () => (reduced() ? null : demo()));
})();
