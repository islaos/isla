// The configuration sample: each option line comments itself out and back, and the island beside it follows.
(function () {
  'use strict';

  const { $, $$ } = window.Respiro;
  const section = $('#configure');

  function mark(line, on) {
    line.setAttribute('aria-pressed', String(on));
    if (on) line.firstChild.textContent = line.firstChild.textContent.replace(/^# /, '');
    else line.firstChild.textContent = `# ${line.firstChild.textContent}`;
    section.classList.toggle(`off-${line.dataset.cfg}`, !on);
  }

  $$('.cfg-line', section).forEach((line) => {
    line.addEventListener('click', () => mark(line, line.getAttribute('aria-pressed') !== 'true'));
    const point = (on) => section.classList.toggle(`at-${line.dataset.cfg}`, on);
    ['pointerenter', 'focus'].forEach((e) => line.addEventListener(e, () => point(true)));
    ['pointerleave', 'blur'].forEach((e) => line.addEventListener(e, () => point(false)));
  });
  section.classList.add('live');
})();
