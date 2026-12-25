// The launcher: the input filters the rows already in the page. `=` works out a sum, `:` searches the
// emoji, `>` lists the clipboard; arrows move and Enter picks, as a combobox.
(function () {
  'use strict';

  const { used } = window.Respiro;
  const box = document.querySelector('[data-demo="launcher"]');
  const input = box.querySelector('input');
  const rows = [...box.querySelectorAll('[role="option"]')];
  const calc = box.querySelector('[data-kind="calc"]');
  const none = box.querySelector('[data-none]');
  const status = box.querySelector('[role="status"]');
  const KINDS = { '=': 'calc', ':': 'emoji', '>': 'clip' };
  let active = 0;

  // Sums only: numbers, + - * / and parentheses, read by descent. NaN for anything else.
  function sum(text) {
    const parts = text.replace(/,/g, '.').match(/\d*\.?\d+|[-+*/()]|\S/g) || [];
    let i = 0;
    const factor = () => {
      const p = parts[i++];
      if (p === '-') return -factor();
      if (p !== '(') return /\d/.test(p || '') ? Number(p) : NaN;
      const inner = expr();
      return parts[i++] === ')' ? inner : NaN;
    };
    const term = () => {
      let v = factor();
      while (parts[i] === '*' || parts[i] === '/') v = parts[i++] === '*' ? v * factor() : v / factor();
      return v;
    };
    const expr = () => {
      let v = term();
      while (parts[i] === '+' || parts[i] === '-') v = parts[i++] === '+' ? v + term() : v - term();
      return v;
    };
    const out = expr();
    return i === parts.length && Number.isFinite(out) ? Math.round(out * 1e6) / 1e6 : NaN;
  }

  const shown = () => rows.filter((r) => !r.hidden);

  function mark(i) {
    const list = shown();
    active = list.length ? (i + list.length) % list.length : 0;
    rows.forEach((r) => r.setAttribute('aria-selected', String(r === list[active])));
    input.setAttribute('aria-activedescendant', list[active]?.id || '');
  }

  function filter() {
    const kind = KINDS[input.value[0]] || 'app';
    const query = input.value
      .slice(kind === 'app' ? 0 : 1)
      .trim()
      .toLowerCase();
    const result = kind === 'calc' ? sum(query) : NaN;
    calc.querySelector('b').textContent = Number.isNaN(result) ? '' : String(result);
    rows.forEach((r) => {
      const hit =
        kind === 'calc' ? !Number.isNaN(result) : `${r.dataset.q || ''} ${r.textContent}`.toLowerCase().includes(query);
      r.hidden = r.dataset.kind !== kind || !hit;
    });
    none.hidden = shown().length > 0;
    status.textContent = '';
    mark(0);
  }

  function pick(row) {
    if (!row) return;
    status.textContent = row.dataset.done.replace('{name}', row.querySelector('b').textContent);
    used('launcher');
  }

  input.addEventListener('input', () => {
    filter();
    used('launcher');
  });
  input.addEventListener('keydown', (e) => {
    const by = { ArrowDown: 1, ArrowUp: -1 }[e.key];
    if (by) mark(active + by);
    else if (e.key === 'Enter') pick(shown()[active]);
    else if (e.key === 'Escape') {
      input.value = '';
      filter();
    } else return;
    e.preventDefault();
  });
  rows.forEach((r) => r.addEventListener('click', () => (mark(shown().indexOf(r)), pick(r))));
  box.querySelectorAll('[data-fill]').forEach((b) =>
    b.addEventListener('click', () => {
      input.value = b.dataset.fill;
      filter();
      used('launcher');
    }),
  );
  filter();
})();
