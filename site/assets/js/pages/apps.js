// The apps page: the area filter over the feature index (instant), and the chip of the section being read.
(function () {
  'use strict';

  const filter = document.querySelector('.idx-filter');
  if (filter) {
    const groups = [...document.querySelectorAll('.idx-g')];
    const apply = () => {
      const area = filter.querySelector(':checked').value;
      groups.forEach((g) => (g.hidden = area !== '' && g.dataset.area !== area));
      // One area alone spreads its rows across the width.
      filter.nextElementSibling.classList.toggle('one', area !== '');
    };
    filter.addEventListener('change', apply);
    filter.hidden = false;
    apply();
  }

  const chips = [...document.querySelectorAll('.chips a')];
  if (!chips.length) return;
  window.Spy(chips, (on) =>
    chips.forEach((a) => (a === on ? a.setAttribute('aria-current', 'true') : a.removeAttribute('aria-current'))),
  );
})();
