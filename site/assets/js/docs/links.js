// A # link beside each docs heading: it goes to the section and copies its address.
(function () {
  'use strict';

  const doc = document.querySelector('.doc');
  if (!doc) return;
  const { t } = window.I18N;

  function add(heading) {
    const id = heading.tagName === 'H2' ? heading.parentElement.id : heading.id;
    if (!id) return;
    const row = Object.assign(document.createElement('div'), { className: `hh hh-${heading.tagName.toLowerCase()}` });
    const link = Object.assign(document.createElement('a'), { className: 'hlink', href: `#${id}` });
    link.setAttribute('aria-label', doc.dataset.link);
    link.innerHTML = '<span aria-hidden="true">#</span><svg aria-hidden="true"><use href="#g-check"/></svg>';
    const status = Object.assign(document.createElement('span'), { className: 'sr' });
    status.setAttribute('role', 'status');
    if (heading.id) link.setAttribute('aria-describedby', heading.id);
    heading.before(row);
    row.append(heading, link, status);
    let timer = 0;

    link.addEventListener('click', async () => {
      clearTimeout(timer);
      try {
        await navigator.clipboard.writeText(new URL(`#${id}`, location.href).href);
      } catch {
        return;
      }
      status.textContent = t('ui.copied');
      link.dataset.state = 'done';
      timer = setTimeout(() => {
        delete link.dataset.state;
        status.textContent = '';
      }, 2000);
    });
  }

  // h3[id] carries its own anchor; the wrapper keeps it, so #options and #original stay where they were.
  doc.querySelectorAll('section > h2, section > h3').forEach(add);
  // The wrappers changed the layout: land again on the address's section.
  if (location.hash) document.getElementById(decodeURIComponent(location.hash.slice(1)))?.scrollIntoView();
})();
