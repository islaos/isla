// The configuration sample: each switch comments its line out and back, and the island beside it
// answers with one motion: an app leaving, a key changing, the whole thing growing. The toggle applies
// at once; the motion only shows what changed, so it can be flipped again mid-way.
(function () {
  'use strict';

  const { $, $$ } = window.Respiro;
  const M = window.Motion;
  const section = $('#configure');
  const source = $('#c-conf');
  const original = source.textContent.split('\n');
  const APP = { tg: 'tg', slack: 'slack', discord: 'discord' };
  const tile = (app) => $(`.launch [data-app="${app}"]`, section);
  const timing = (ms) => ({ duration: ms, easing: M.token('--ease-out') });

  // The text the copy button takes: the sample as the switches leave it.
  function write() {
    const off = new Set($$('.opt[aria-checked="false"]', section).map((o) => o.dataset.cfg));
    const at = { tg: 1, slack: 2, discord: 3, scale: 4 };
    source.textContent = original
      .map((line, i) => ([...off].some((k) => at[k] === i) ? line.replace(/^(\s*)/, '$1# ') : line))
      .join('\n');
  }

  // Tiles slide from where they were to where the new layout puts them; one that left fades in place.
  function regroup(change) {
    const items = $$('.launch li:not(.ghost)', section);
    const before = new Map(items.map((li) => [li, li.offsetParent ? [li.offsetLeft, li.offsetTop] : null]));
    change();
    items.forEach((li) => {
      const was = before.get(li);
      if (li.offsetParent && was) {
        const [dx, dy] = [was[0] - li.offsetLeft, was[1] - li.offsetTop];
        if (dx || dy) li.animate([{ transform: `translate(${dx}px, ${dy}px)` }, { transform: 'none' }], timing(280));
      } else if (li.offsetParent)
        li.animate(
          [
            { opacity: 0, transform: 'scale(0.8)' },
            { opacity: 1, transform: 'none' },
          ],
          timing(280),
        );
      else if (was) leave(li, was);
    });
  }

  function leave(li, [left, top]) {
    const ghost = li.cloneNode(true);
    ghost.removeAttribute('data-app');
    ghost.className = 'ghost';
    ghost.setAttribute('aria-hidden', 'true');
    Object.assign(ghost.style, { left: `${left}px`, top: `${top}px` });
    li.parentElement.append(ghost);
    ghost.animate([{ opacity: 1 }, { opacity: 0, transform: 'scale(0.6)' }], timing(200)).onfinish = () =>
      ghost.remove();
  }

  // The keys that changed drop into place under their app.
  function rekey(app) {
    const keys = [...$$('.ks > span', tile(app))].find((k) => k.offsetParent);
    keys?.animate(
      [
        { opacity: 0, transform: 'translateY(-10px)' },
        { opacity: 1, transform: 'none' },
      ],
      timing(280),
    );
  }

  function toggle(opt) {
    const on = opt.getAttribute('aria-checked') !== 'true';
    const key = opt.dataset.cfg;
    const change = () => {
      opt.setAttribute('aria-checked', String(on));
      section.classList.toggle(`off-${key}`, !on);
      write();
    };
    window.Respiro.used('configure');
    if (M.still()) return change();
    if (key === 'tg') return regroup(change);
    change();
    if (APP[key]) rekey(APP[key]);
    return null;
  }

  $$('.opt', section).forEach((opt) => opt.addEventListener('click', () => toggle(opt)));
})();
