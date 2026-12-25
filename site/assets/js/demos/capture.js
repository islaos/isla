// Capture on one frozen screen: a tool in the bar changes what the screen does. Choosing a tool already
// shows its result, so keys and screen readers need no pointer; dragging and tapping only refine it.
(function () {
  'use strict';

  const { used } = window.Respiro;
  const { allows } = window.Motion;
  const box = document.querySelector('[data-demo="capture"]');
  const stage = box.querySelector('.cp-stage');
  const tools = [...box.querySelectorAll('[data-tool]')];
  const hint = box.querySelector('.cp-hint');
  const sel = box.querySelector('.cp-sel');
  const chip = box.querySelector('.cp-chip');
  const clock = box.querySelector('.cp-time');
  let timer = 0;
  let from = null;

  const area = (x, y, w, h) =>
    Object.assign(sel.style, { left: `${x}%`, top: `${y}%`, width: `${w}%`, height: `${h}%` });

  // The recording clock counts while the record tool shows.
  function record(on) {
    clearInterval(timer);
    let s = 0;
    clock.textContent = '0:00';
    if (on && allows('shimmer'))
      timer = setInterval(() => (clock.textContent = `0:${String((s = (s + 1) % 60)).padStart(2, '0')}`), 1000);
  }

  function choose(tool) {
    const id = tool.dataset.tool;
    stage.dataset.tool = id;
    tools.forEach((t) => t.setAttribute('aria-pressed', String(t === tool)));
    hint.textContent = tool.dataset.hint;
    chip.textContent = tool.dataset.chip || '';
    area(12, 24, 42, 46);
    record(id === 'rec');
  }

  const percent = (e) => {
    const r = stage.getBoundingClientRect();
    return [((e.clientX - r.left) / r.width) * 100, ((e.clientY - r.top) / r.height) * 100];
  };

  function move(e) {
    if (!from) return;
    const [x, y] = percent(e);
    area(Math.min(x, from[0]), Math.min(y, from[1]), Math.abs(x - from[0]), Math.abs(y - from[1]));
  }

  function tap(e) {
    const tool = stage.dataset.tool;
    const hit = e.target.closest('[data-color]');
    if (tool === 'color' && hit) chip.textContent = hit.dataset.color;
    if (tool === 'text') stage.dataset.win = e.target.closest('.cp-win')?.dataset.win || stage.dataset.win;
    used('capture');
  }

  tools.forEach((t) =>
    t.addEventListener('click', () => {
      choose(t);
      used('capture');
    }),
  );
  stage.addEventListener('pointerdown', (e) => {
    if (stage.dataset.tool !== 'area') return;
    from = percent(e);
    stage.setPointerCapture(e.pointerId);
  });
  stage.addEventListener('pointermove', move);
  stage.addEventListener('pointerup', (e) => {
    // A tap with no drag takes the whole screen, as in Capture.
    if (from && Math.hypot(percent(e)[0] - from[0], percent(e)[1] - from[1]) < 3) area(0, 0, 100, 100);
    from = null;
  });
  stage.addEventListener('click', tap);
  choose(tools[0]);
})();
