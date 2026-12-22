// The copy buttons: [data-copy="#id"] copies that element's text and says so for a moment.
(function () {
  'use strict';

  const { t } = window.I18N;
  document.querySelectorAll('[data-copy]').forEach((b) => {
    const label = b.textContent;
    b.addEventListener('click', async () => {
      try {
        await navigator.clipboard.writeText(document.querySelector(b.dataset.copy).innerText);
        b.textContent = t('ui.copied');
      } catch {
        b.textContent = t('ui.copyFail');
      }
      setTimeout(() => {
        b.textContent = label;
      }, 1800);
    });
  });
})();
