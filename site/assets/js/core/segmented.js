// The segmented control's sliding selection, for every [data-seg] (ui/seg.css): tabs, a pressed-button
// switch or a radio group. The logic stays with its owner; this only watches which item is selected.
// A copy of the labels, drawn as selected, lies over the items and is clipped to the selected one, so
// the pill slides and the text changes colour exactly where the pill is. A CSS transition on clip-path
// retargets mid-flight, so it is interruptible; keyboard changes jump.
(function () {
  'use strict';

  const SELECTED = '[aria-selected="true"], [aria-pressed="true"], :checked, :has(:checked)';

  function enhance(seg) {
    const items = [...seg.querySelectorAll(':scope > button, :scope > label')];
    const over = document.createElement('span');
    over.className = 'seg-over';
    over.setAttribute('aria-hidden', 'true');
    const copies = items.map((item) =>
      over.appendChild(Object.assign(document.createElement('span'), { textContent: item.textContent.trim() })),
    );
    seg.append(over);

    function place(jump) {
      const on = items.find((item) => item.matches(SELECTED));
      if (!on || !seg.offsetWidth) return;
      items.forEach((item, i) => {
        Object.assign(copies[i].style, {
          left: `${item.offsetLeft}px`,
          top: `${item.offsetTop}px`,
          width: `${item.offsetWidth}px`,
          height: `${item.offsetHeight}px`,
        });
      });
      const right = over.offsetWidth - on.offsetLeft - on.offsetWidth;
      const bottom = over.offsetHeight - on.offsetTop - on.offsetHeight;
      over.classList.toggle('jump', jump);
      over.style.clipPath = `inset(${on.offsetTop}px ${right}px ${bottom}px ${on.offsetLeft}px round 999px)`;
      seg.classList.add('seg-on');
    }

    let byKey = false;
    seg.addEventListener('keydown', () => (byKey = true));
    seg.addEventListener('pointerdown', () => (byKey = false));
    const move = () => place(byKey);
    new MutationObserver(move).observe(seg, {
      subtree: true,
      attributes: true,
      attributeFilter: ['aria-selected', 'aria-pressed'],
    });
    seg.addEventListener('change', move);
    seg.addEventListener('seg:sync', () => place(true));
    new ResizeObserver(() => place(true)).observe(seg);
    document.fonts?.ready.then(() => place(true));
  }

  document.querySelectorAll('[data-seg]').forEach(enhance);
})();
