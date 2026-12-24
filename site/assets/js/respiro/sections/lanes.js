// The frame rate lanes: one tenth of a second of motion at 60 and 240 frames a second, slowed 8 times
// so a 60 Hz screen can show both. Every frame is left behind as a mark, which is all that shows when
// motion is off. Runs after island.js (window.Respiro).
(function () {
  'use strict';

  const { $, $$, allows, still } = window.Respiro;
  const GLIDE = 0.1;
  const SLOW = 8;
  const HOLD = 0.6;

  const figure = $('#lanes');
  const button = $('#lane-pause');
  const lanes = $$('.lane', figure).map((el) => {
    const run = $('.lane-run', el);
    const frames = Math.round(Number(el.dataset.fps) * GLIDE);
    for (let i = 0; i <= frames; i++) {
      const mark = document.createElement('i');
      mark.style.left = `${(i / frames) * 100}%`;
      run.appendChild(mark);
    }
    const dot = document.createElement('b');
    run.appendChild(dot);
    return { dot, frames };
  });

  let raf = 0;
  let start = 0;
  let seen = false;
  let paused = false;

  // Each lane shows the last frame it would have drawn by now.
  function draw(now) {
    const t = ((now - start) / 1000) % (GLIDE * SLOW + HOLD);
    const p = Math.min(1, t / (GLIDE * SLOW));
    lanes.forEach(({ dot, frames }) => {
      dot.style.transform = `translateX(${(Math.floor(p * frames) / frames) * 100}%)`;
    });
    raf = requestAnimationFrame(draw);
  }

  function update() {
    const moving = !still() && allows('shimmer');
    button.hidden = !moving;
    figure.classList.toggle('live', moving);
    cancelAnimationFrame(raf);
    if (moving && seen && !paused) raf = requestAnimationFrame(draw);
  }

  button.addEventListener('click', () => {
    paused = !paused;
    button.setAttribute('aria-pressed', String(paused));
    update();
  });
  new IntersectionObserver((es) => {
    seen = es[es.length - 1].isIntersecting;
    update();
  }).observe(figure);
  window.Respiro.RM.addEventListener('change', update);
  start = performance.now();
  update();
})();
