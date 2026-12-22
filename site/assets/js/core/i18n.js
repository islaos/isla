// The page's strings for scripts: reads the JSON block render.js writes into every page (#i18n) and
// publishes window.I18N, t(key, vars) with {name} placeholders. Runs first in every page.
(function () {
  'use strict';

  let data = {};
  try {
    data = JSON.parse(document.getElementById('i18n').textContent);
  } catch {
    data = {};
  }
  const t = (key, vars) => (data[key] ?? key).replace(/\{(\w+)\}/g, (m, k) => (vars && k in vars ? vars[k] : m));
  window.I18N = { t, lang: document.documentElement.lang };
})();
