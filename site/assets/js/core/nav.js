// Fits the header in every language: whatever does not fit beside the brand and the pill moves into a menu.
(function () {
  'use strict';

  const top = document.querySelector('.top');
  if (!top) return;
  const nav = top.querySelector('nav');
  const brand = top.querySelector('.brand');
  const more = top.querySelector('.more-nav');
  const list = more.querySelector('ul');
  // In page order; data-fold says who leaves first (1) and who last.
  const items = [...nav.querySelectorAll('[data-fold]')];
  const order = [...items].sort((a, b) => a.dataset.fold - b.dataset.fold);
  // Half the width of the fixed pill at its widest while the header is on screen (page.js sends it).
  let reach = 0;

  function room() {
    const cs = getComputedStyle(top);
    const box = top.getBoundingClientRect().width;
    const inner = box - parseFloat(cs.paddingLeft) - parseFloat(cs.paddingRight);
    const free = inner - brand.getBoundingClientRect().width - 16;
    // Under 720px the header sits below the pill, so only the brand limits it.
    if (!reach || window.innerWidth < 720) return free;
    return Math.min(free, box / 2 - parseFloat(cs.paddingRight) - reach - 12);
  }

  function reset() {
    top.classList.remove('tight', 'compact');
    more.hidden = true;
    more.open = false;
    items.forEach((el) => nav.insertBefore(el, el.dataset.fold === '6' ? null : more));
    list.textContent = '';
  }

  function fold(el) {
    more.hidden = false;
    const li = document.createElement('li');
    li.dataset.at = items.indexOf(el);
    li.append(el);
    list.insertBefore(li, [...list.children].find((o) => +o.dataset.at > +li.dataset.at) || null);
  }

  function fit() {
    reset();
    const max = room();
    const over = () => nav.getBoundingClientRect().width > max;
    if (over()) top.classList.add('tight');
    for (const el of order) {
      if (!over()) return;
      // The language code goes before the last link does.
      if (el.dataset.fold === '5') top.classList.add('compact');
      if (over()) fold(el);
    }
  }

  top.classList.add('fit');
  let frame = 0;
  const later = () => {
    cancelAnimationFrame(frame);
    frame = requestAnimationFrame(fit);
  };
  window.addEventListener('isla:pill', (e) => {
    reach = e.detail;
    later();
  });
  window.addEventListener('resize', later);
  if (document.fonts) document.fonts.ready.then(later);
  fit();
})();
