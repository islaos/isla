// The workspace strip: numbered cells and an accent lens that springs between them.
(function () {
  'use strict';

  const { Spring, Ticker, h } = window.Isla;

  // WorkspaceStrip.qml: 20 px cells, an accent lens that springs between them.
  function workspaceStrip(opts) {
    const cell = 20, gap = 1;
    const root = h('span', 'i-ws');
    const lens = h('span', 'i-ws-lens');
    const buttons = [];
    root.append(lens);
    opts.items.forEach((item, i) => {
      const tag = opts.onPick ? 'button' : 'span';
      const b = h(tag, 'i-ws-cell', item.label);
      if (opts.onPick) {
        b.type = 'button';
        b.setAttribute('aria-label', item.title || 'Workspace ' + item.label);
        b.addEventListener('click', (e) => {
          e.stopPropagation();
          opts.onPick(i);
        });
      }
      buttons.push(b);
      root.append(b);
    });
    root.style.width = opts.items.length * (cell + gap) - gap + 'px';
    const spring = new Spring((opts.active || 0) * (cell + gap), 0.3, 0.82, 0.05);
    const paint = () => {
      lens.style.transform = `translateX(${spring.value}px)`;
    };
    paint();
    const mark = (i) => {
      buttons.forEach((b, j) => {
        b.classList.toggle('is-active', j === i);
        if (opts.onPick) {
          if (j === i) b.setAttribute('aria-current', 'true');
          else b.removeAttribute('aria-current');
        }
      });
    };
    mark(opts.active || 0);
    root.setActive = (i) => {
      mark(i);
      spring.set(i * (cell + gap));
      if (!spring.moving) {
        paint();
        return;
      }
      Ticker.add((dt) => {
        spring.step(dt);
        paint();
        return spring.moving;
      });
    };
    return root;
  }

  window.Isla.workspaceStrip = workspaceStrip;
})();
