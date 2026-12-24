// The code blocks (ui/code.css). [data-copy="#id"] copies that element's text and confirms in place:
// the icon turns into a check and the label says so, in the same width. A block that scrolls sideways
// fades at whichever edge has more.
(function () {
  'use strict';

  const { t } = window.I18N;
  const M = window.Motion;
  const icon = (name) => `<svg class="copy-${name}" aria-hidden="true"><use href="#g-${name}"/></svg>`;

  function wire(button) {
    const label = button.textContent.trim();
    button.dataset.quiet = '';
    button.innerHTML = `<span class="copy-icons">${icon('copy')}${icon('check')}</span><span class="copy-labels"><span></span><span aria-hidden="true"></span></span>`;
    const [idle, done] = button.querySelector('.copy-labels').children;
    // Beside the button, so the confirmation is announced without renaming it.
    const status = Object.assign(document.createElement('span'), { className: 'sr' });
    status.setAttribute('role', 'status');
    button.after(status);
    idle.textContent = label;
    done.textContent = t('ui.copied');
    let timer = 0;

    button.addEventListener('click', async () => {
      clearTimeout(timer);
      try {
        await navigator.clipboard.writeText(document.querySelector(button.dataset.copy).textContent);
        done.textContent = status.textContent = t('ui.copied');
        button.dataset.state = 'done';
        M.track('code_copy', { block: button.dataset.copy.slice(1) });
      } catch {
        done.textContent = status.textContent = t('ui.copyFail');
        button.dataset.state = 'fail';
      }
      timer = setTimeout(() => {
        delete button.dataset.state;
        status.textContent = '';
      }, 2000);
    });
  }

  function fade(pre) {
    const update = () => {
      const left = Math.abs(pre.scrollLeft);
      pre.classList.toggle('fade-left', left > 1);
      pre.classList.toggle('fade-right', left + pre.clientWidth < pre.scrollWidth - 1);
    };
    pre.addEventListener('scroll', update, { passive: true });
    new ResizeObserver(update).observe(pre);
  }

  document.querySelectorAll('[data-copy]').forEach(wire);
  document.querySelectorAll('.code pre').forEach(fade);
})();
