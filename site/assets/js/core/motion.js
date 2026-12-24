// What motion this visit may afford, for every script: window.Motion. framebudget's decision
// (assets/js/budget/budget.js) is read from <html>; an effect is allowed until the boot script says
// otherwise, and reduced motion holds the page still whatever the tier.
(function () {
  'use strict';

  const reduced = window.matchMedia('(prefers-reduced-motion: reduce)');
  function allows(effect) {
    const fx = document.documentElement.dataset.framebudgetEffects;
    return fx === undefined || fx.split(/\s+/).includes(effect);
  }
  const still = () => reduced.matches || !allows('entrances');
  // A token from motion/tokens.css, for the Web Animations API.
  const token = (name) => getComputedStyle(document.documentElement).getPropertyValue(name).trim();
  const track = (name, params) => window.IslaAnalytics?.track(name, params);

  window.Motion = { reduced, allows, still, token, track };
})();
