// Shared by the release artworks. To cut new art, change VERSION and run ./art/render.sh release
(function () {
  'use strict';

  const VERSION = '0.9.0';
  const LINE = 'NixOS and Hyprland, run from one pill.';

  document.querySelectorAll('[data-version]').forEach((el) => (el.textContent = VERSION));
  document.querySelectorAll('[data-line]').forEach((el) => (el.textContent = LINE));
  // This page sits one folder deeper than the kit's default icon path.
  Isla.cfg.iconBase = '../../../assets/img/icons/';
  Isla.hydrate();
  // The kit's still frame reads 21:59; these skies are a morning.
  document.querySelectorAll('.clock').forEach((el) => (el.textContent = '10:09'));
  Art.ready();
})();
