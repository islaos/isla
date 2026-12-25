// The keybindings filter: every group shows and rows that do not match hide, at once. Terms match keys, descriptions and group names.
(function () {
  'use strict';

  const box = document.querySelector('.kbs');
  if (!box) return;
  const input = box.querySelector('input');
  const none = box.querySelector('.kb-none');
  // Case, accents and the direction marks of right-to-left pages do not count.
  const fold = (s) =>
    s
      .normalize('NFD')
      .replace(/[\p{M}⁦-⁩]/gu, '')
      .toLowerCase();
  const groups = [...box.querySelectorAll('[role="tabpanel"]')].map((panel) => ({
    panel,
    rows: [...panel.querySelectorAll('tbody tr')].map((tr) => {
      const keys = [...tr.querySelectorAll('kbd')].map((k) => k.textContent);
      const text = fold(`${panel.querySelector('.tab-h').textContent} ${tr.cells[1].textContent} ${keys.join(' ')}`);
      return { tr, text, words: text.split(/\s+/) };
    }),
  }));
  // One letter is a key or a whole word, so "super s" is not every row with an s in it.
  const has = (row, term) => (term.length === 1 ? row.words.includes(term) : row.text.includes(term));

  function apply() {
    const terms = fold(input.value)
      .split(/[\s+]+/)
      .filter(Boolean);
    let found = 0;
    for (const { panel, rows } of groups) {
      let here = 0;
      for (const row of rows) {
        row.tr.hidden = !terms.every((term) => has(row, term));
        if (!row.tr.hidden) here++;
      }
      panel.toggleAttribute('data-none', terms.length > 0 && !here);
      found += here;
    }
    box.classList.toggle('filtering', terms.length > 0);
    none.textContent = terms.length && !found ? none.dataset.text : '';
  }

  const clear = () => {
    input.value = '';
    apply();
  };
  input.addEventListener('input', apply);
  input.addEventListener('keydown', (e) => e.key === 'Escape' && input.value && (e.preventDefault(), clear()));
  // A link into the groups must land on its row, so it drops the filter.
  addEventListener('hashchange', clear);
  box.querySelector('.kb-find').hidden = false;
  apply();
})();
