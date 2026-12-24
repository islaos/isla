// Lets the browser's find and fragment links reach a closed tab: hidden panels become hidden="until-found", and a match opens its tab.
(function () {
  'use strict';

  function keep(panel) {
    const closed = panel.hasAttribute('hidden');
    if (closed && panel.getAttribute('hidden') !== 'until-found') panel.setAttribute('hidden', 'until-found');
    // A closed panel keeps an empty box, which must not take a Tab stop.
    panel.tabIndex = closed ? -1 : 0;
  }

  document.querySelectorAll('[data-tabs][data-on] [role="tabpanel"]').forEach((panel) => {
    new MutationObserver(() => keep(panel)).observe(panel, { attributes: true, attributeFilter: ['hidden'] });
    panel.addEventListener('beforematch', () => document.getElementById(panel.getAttribute('aria-labelledby')).click());
    keep(panel);
  });
})();
