// The themes demo's registry: the built-ins, the Noctalia sample palettes and the theme file, each resolved for a mode.
(function () {
  'use strict';

  const S = window.IslaSite;
  const { Color: C, themeFile } = S;

  // Invented desktop palettes standing in for Noctalia's colors.json, each
  // in its dark and light mode (Noctalia rewrites the file on Super+Shift+T).
  const PALETTES = {
    heather: {
      name: 'Heather',
      dark: { surface: '#2a2433', surface_container: '#332c3d', surface_container_high: '#3d3548', on_surface: '#ece4f4', on_surface_variant: '#c9bfd6', outline: '#8e849b', primary: '#c8a6ff', on_primary: '#2e1a4d', error: '#ffb4ab' },
      light: { surface: '#f8f2fb', surface_container: '#efe8f3', surface_container_high: '#e8e0ed', on_surface: '#1f1a24', on_surface_variant: '#4b4453', outline: '#7c7484', primary: '#7651b8', on_primary: '#ffffff', error: '#ba1a1a' },
    },
    fjord: {
      name: 'Fjord',
      dark: { surface: '#1d2528', surface_container: '#252f33', surface_container_high: '#2e393e', on_surface: '#e1eaec', on_surface_variant: '#bfc8cb', outline: '#89989c', primary: '#7fd0dc', on_primary: '#00363d', error: '#ffb4ab' },
      light: { surface: '#f4fafb', surface_container: '#e9f1f2', surface_container_high: '#e1eaec', on_surface: '#161d1f', on_surface_variant: '#3f484a', outline: '#6f797b', primary: '#00687a', on_primary: '#ffffff', error: '#ba1a1a' },
    },
    ember: {
      name: 'Ember',
      dark: { surface: '#2b221d', surface_container: '#352a24', surface_container_high: '#40332c', on_surface: '#f2e2d9', on_surface_variant: '#d7c2b8', outline: '#a08d83', primary: '#ffb68d', on_primary: '#522300', error: '#ffb4ab' },
      light: { surface: '#fff8f5', surface_container: '#f8ebe4', surface_container_high: '#f2e3dc', on_surface: '#221a15', on_surface_variant: '#52443c', outline: '#85736a', primary: '#8f4c25', on_primary: '#ffffff', error: '#ba1a1a' },
    },
  };

  // The theme file the editor starts with: docs/themes/example-dusk.json.
  const DUSK = JSON.stringify(
    { name: 'Dusk', variant: 'dark', extends: 'dark', tokens: { sheet: '#0b0d14', ink: '#f5f3ef', accent: '#f0a35e', danger: '#ec8a8c' } },
    null,
    2
  );

  // Noctalia's own roles as a theme file would give them (builtins.js).
  function noctaliaFile(p, mode) {
    const tokens = {
      sheet: p.surface,
      raised: p.surface_container,
      overlay: p.surface_container_high,
      ink: p.on_surface,
      inkDim: p.on_surface_variant,
      inkFaint: p.outline,
      accent: p.primary,
      inkOnAccent: p.on_primary,
      danger: p.error,
    };
    return JSON.stringify({ variant: mode, tokens });
  }

  // A resolved theme: what to put on the island's host (`cls`, `data`,
  // inline `props`), its swatch [sheet, raised, ink, accent], and the
  // accent the theme asks for beside the one shown, for the readout.
  function resolved(base, derived) {
    const p = derived.props;
    return Object.assign(base, {
      swatch: [p['--pill'], p['--raised'], p['--ink'], p['--accent']],
      sheet: p['--pill'],
      accent: p['--accent'],
      asked: derived.asked,
    });
  }

  // The built-ins never change: derived once each.
  const memo = new Map();
  function derivedOnce(source) {
    if (!memo.has(source)) memo.set(source, themeFile(source));
    return memo.get(source);
  }

  // Every theme of `mode` ('dark' or 'light'): the built-in of the mode,
  // Noctalia on `palette`, and the theme file when its variant is the mode.
  function themesFor(mode, palette, file) {
    const builtin = mode === 'dark' ? { id: 'dark', name: 'Dark', cls: '' } : { id: 'light', name: 'Light', cls: 'isla-theme-light' };
    const out = [resolved(builtin, derivedOnce(`{"extends":"${mode}"}`))];
    const noctalia = { id: 'noctalia', name: 'Noctalia', cls: 'isla-theme-noctalia', data: { palette, mode } };
    out.push(resolved(noctalia, derivedOnce(noctaliaFile(PALETTES[palette][mode], mode))));
    if (file && file.variant === mode) out.push(resolved({ id: 'file', name: file.name, cls: '', props: file.props }, file));
    return out;
  }

  // "4.6:1", rounded down so the readout never claims more than holds.
  function ratio(a, b) {
    return (Math.floor(C.contrast(C.parse(a), C.parse(b)) * 10) / 10).toFixed(1) + ':1';
  }

  S.Themes = { PALETTES, DUSK, themesFor, ratio };
})();
