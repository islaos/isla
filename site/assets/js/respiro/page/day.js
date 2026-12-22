// A day with the island: the six steps beside the fixed pill, their time tabs and the pill's moment for
// each. Runs before page.js; adds buildDay and dayStep to window.Respiro.
(function () {
  'use strict';

  const { $, $$, still, keysHTML } = window.Respiro;

  // Arrow keys, Home and End move between tabs.
  function roving(list, ids, pick) {
    list.addEventListener('keydown', (e) => {
      const k = { ArrowRight: 1, ArrowDown: 1, ArrowLeft: -1, ArrowUp: -1 }[e.key];
      if (!k && e.key !== 'Home' && e.key !== 'End') return;
      e.preventDefault();
      const i = ids.indexOf($('[aria-selected="true"]', list).dataset.v);
      const n = e.key === 'Home' ? 0 : e.key === 'End' ? ids.length - 1 : (i + k + ids.length) % ids.length;
      pick(ids[n], true);
    });
  }

  // A day with the island: each step sets the fixed pill to its moment.
  const T = window.I18N.t;
  const DAY = [
    { id: 'rest', time: '08:58', keys: [] },
    { id: 'switch', time: '09:12', keys: [] },
    { id: 'meeting', time: '09:50', keys: ['Super', 'Alt', 'J'] },
    { id: 'message', time: '11:04', keys: [] },
    { id: 'music', time: '14:30', keys: ['Super', 'S'] },
    { id: 'control', time: '18:10', keys: ['Super', 'C'] },
  ].map((d, i) => ({ ...d, title: T(`day.${i + 1}.title`), text: T(`day.${i + 1}.text`) }));

  function buildDay() {
    $('#daysteps').innerHTML = DAY.map(
      (d, i) =>
        `<article class="step" data-i="${i}" id="step-${d.id}" aria-labelledby="st-${d.id}"><time class="num">${d.time}</time><h3 id="st-${d.id}">${d.title}</h3><p>${d.text}</p>${d.keys.length ? `<span class="keys">${keysHTML(d.keys)}</span>` : ''}</article>`
    ).join('');
    const tabs = $('#daytabs');
    tabs.innerHTML = DAY.map(
      (d, i) =>
        `<button type="button" role="tab" aria-selected="${i === 0}" tabindex="${i === 0 ? 0 : -1}" data-v="${d.id}" aria-controls="step-${d.id}">${d.time}</button>`
    ).join('');
    const go = (id, focus) => {
      $('#step-' + id).scrollIntoView({ behavior: still() ? 'auto' : 'smooth', block: 'center' });
      if (focus) $(`[data-v="${id}"]`, tabs).focus();
    };
    tabs.addEventListener('click', (e) => {
      const b = e.target.closest('button');
      if (b) go(b.dataset.v);
    });
    roving(
      tabs,
      DAY.map((d) => d.id),
      go
    );
  }
  function dayStep(isl, i) {
    const d = DAY[i];
    $$('.step').forEach((s) => s.classList.toggle('on', +s.dataset.i === i));
    $$('#daytabs button').forEach((b) => {
      const on = b.dataset.v === d.id;
      b.setAttribute('aria-selected', on);
      b.tabIndex = on ? 0 : -1;
    });
    isl.clear();
    isl.busy = false;
    isl.fixedClock = true;
    isl.setClock(d.time);
    if (isl.state !== d.id) isl.set(d.id);
  }


  Object.assign(window.Respiro, { buildDay, dayStep });
})();
