// Reads a theme file and derives its full token set, after Isla's theme service, as the island demo's custom properties.
(function () {
  'use strict';

  const C = window.IslaSite.Color;

  const NAMES = ['rest', 'sheet', 'raised', 'raisedHigh', 'overlay', 'hover', 'selected', 'input', 'ink', 'inkDim', 'inkFaint', 'inkDisabled', 'line', 'border', 'fill', 'fillHover', 'fillPress', 'accent', 'inkOnAccent', 'accentTint', 'accentTint2', 'danger', 'dangerTint', 'inkOnDanger', 'success', 'successFill', 'inkOnSuccess', 'successTint', 'warning', 'warningTint', 'tip', 'tipInk', 'scrim', 'shadow', 'restShadow', 'knob', 'bubbleOut'];
  const KEYS = ['name', 'variant', 'extends', 'tokens', 'contrast', 'ladder'];
  const TARGETS = { dark: [12, 7, 4.6, 3], light: [9, 6.2, 4.6, 3] };
  const LADDERS = { dark: 1.28, light: 1.09 };
  const WHITE = C.rgba(1, 1, 1, 1);
  const BLACK = C.rgba(0, 0, 0, 1);

  // The built-in themes a file may extend, on the brand palette (Laguna).
  const BUILTINS = {
    dark: { sheet: '#000000', ink: '#ffffff', accent: '#49a2fe', danger: '#f45058' },
    light: { rest: '#f9fafc', sheet: '#eff1f5', raised: '#e5e7ed', overlay: '#f9fafc', hover: '#e2e4ea', ink: '#474962', accent: '#49a2fe' },
  };

  function surfaces(t, dark, ladder) {
    const s = { sheet: t.sheet, rest: t.rest || t.sheet };
    s.raised = t.raised || C.step(s.sheet, t.ink, ladder);
    s.raisedHigh = t.raisedHigh || (dark && t.overlay ? t.overlay : C.step(s.raised, t.ink, ladder));
    s.overlay = t.overlay || (dark ? s.raisedHigh : C.mix(s.sheet, WHITE, 0.65));
    s.hover = t.hover || C.step(s.sheet, t.ink, ladder);
    s.input = t.input || (dark ? s.raised : s.overlay);
    return s;
  }

  // Ink held to its target on every surface, the quieter levels the same
  // hue toward the sheet as far as their targets allow.
  function text(t, s, dark, fix) {
    const goal = TARGETS[dark ? 'dark' : 'light'];
    const bgs = [s.rest, s.sheet, s.raised, s.raisedHigh, s.overlay, s.hover, s.input];
    const reach = C.worst(dark ? WHITE : BLACK, bgs);
    const ink = fix ? C.legibleOn(t.ink, bgs, Math.min(goal[0], Math.max(7, 0.9 * reach)), dark) : t.ink;
    const want = [Math.max(5.5, Math.min(goal[1], (goal[1] / goal[0]) * C.worst(ink, bgs))), goal[2], goal[3]];
    const out = { ink, bgs };
    ['inkDim', 'inkFaint', 'inkDisabled'].forEach((name, i) => {
      if (t[name]) out[name] = fix ? C.legibleOn(t[name], bgs, want[i], dark) : t[name];
      else out[name] = C.quieter(ink, s.sheet, bgs, want[i]);
    });
    return out;
  }

  function selected(t, s, ink, accent, dark) {
    if (t.selected) return t.selected;
    let pick = s.sheet;
    for (let k = 1; k <= 16; k++) {
      const c = C.mix(s.sheet, accent, ((dark ? 0.34 : 0.22) * k) / 16);
      if (C.contrast(ink.inkFaint, c) < 4.5 || C.contrast(ink.inkDisabled, c) < 3) break;
      pick = c;
    }
    return pick;
  }

  // What each mode falls back to where the theme gives nothing.
  const SEEDS = {
    dark: { accent: '#8caaee', danger: '#e78284', success: '#5ccf8f', shadow: 'rgba(0, 0, 0, 0.55)', restShadow: 'rgba(0, 0, 0, 0)' },
    light: { accent: '#1e66f5', danger: '#d20f39', success: '#1a7048', shadow: 'rgba(16, 24, 40, 0.18)', restShadow: 'rgba(16, 24, 40, 0.16)' },
  };
  const ALPHAS = { dark: [0.14, 0.12, 0.17], light: [0.13, 0.07, 0.11] };

  // The tokens the island demo draws with, from the theme's own or derived.
  function derive(variant, given, ladder, fix) {
    const dark = variant !== 'light';
    const seed = (k) => given[k] || C.parse(SEEDS[variant][k]);
    const s = surfaces(given, dark, ladder || LADDERS[variant]);
    const ink = text(given, s, dark, fix);
    const bgs = ink.bgs.concat([selected(given, s, ink, seed('accent'), dark)]);
    const legible = (c) => (fix ? C.legibleOn(c, bgs, 4.5, dark) : c);
    const accent = legible(seed('accent'));
    const [line, fill, fillHover] = ALPHAS[variant].map((a) => C.alpha(ink.ink, a));
    return Object.assign({}, s, {
      ink: ink.ink,
      inkDim: ink.inkDim,
      inkFaint: ink.inkFaint,
      accent,
      inkOnAccent: C.inkOn(accent, given.inkOnAccent),
      danger: legible(seed('danger')),
      success: legible(seed('success')),
      line: given.line || line,
      fill: given.fill || fill,
      fillHover: given.fillHover || fillHover,
      shadow: seed('shadow'),
      restShadow: seed('restShadow'),
    });
  }

  const isObject = (v) => v !== null && typeof v === 'object' && !Array.isArray(v);

  // The file's one JSON object, or null with the reason noted.
  function readJson(source, notes) {
    let raw;
    try {
      raw = JSON.parse(source);
    } catch (e) {
      notes.push(`Not valid JSON (${e.message}).`);
      return null;
    }
    if (isObject(raw)) return raw;
    notes.push('The file must hold one JSON object.');
    return null;
  }

  // The variant the file asks for or inherits; '' when neither.
  function variantOf(raw, parent, notes) {
    if (parent && !BUILTINS[parent]) notes.push(`Extends "${parent}": this demo knows "dark" and "light".`);
    if (raw.variant === 'dark' || raw.variant === 'light') return raw.variant;
    return BUILTINS[parent] ? parent : '';
  }

  // The file's checked fields, problems as notes; null when unusable.
  function readFile(source, notes) {
    const raw = readJson(source, notes);
    if (!raw) return null;
    Object.keys(raw).filter((k) => !KEYS.includes(k)).forEach((k) => notes.push(`Unknown key "${k}" ignored.`));
    const parent = raw.extends === undefined ? '' : String(raw.extends);
    const variant = variantOf(raw, parent, notes);
    if (!variant) {
      notes.push('Needs "variant" ("dark" or "light") or "extends".');
      return null;
    }
    const named = typeof raw.name === 'string' && raw.name.trim() !== '';
    const ladder = typeof raw.ladder === 'number' && raw.ladder >= 1 && raw.ladder <= 3;
    return {
      name: named ? raw.name.trim() : 'my-theme',
      variant,
      parent,
      tokens: isObject(raw.tokens) ? raw.tokens : {},
      ladder: ladder ? raw.ladder : 0,
      fix: raw.contrast !== 'exact',
    };
  }

  // The given colors: the parent's, then the file's; bad values noted.
  function given(file, notes) {
    const out = {};
    const base = BUILTINS[file.parent] || {};
    Object.keys(base).forEach((k) => (out[k] = C.parse(base[k])));
    Object.keys(file.tokens).forEach((k) => {
      if (!NAMES.includes(k)) return notes.push(`Unknown token "${k}" ignored.`);
      const c = C.parse(file.tokens[k]);
      if (c) out[k] = c;
      else notes.push(`"${k}" is not a color, falls back.`);
    });
    ['sheet', 'ink'].forEach((k) => {
      if (!out[k]) {
        notes.push(`No usable "${k}": the built-in ${file.variant} theme's stands in.`);
        out[k] = C.parse(BUILTINS[file.variant][k]);
      }
    });
    return out;
  }

  // The island's custom properties for a theme file's text:
  // { ok, name, variant, props, asked, notes }; ok is false when unusable,
  // `asked` the accent the file (or its parent) gives, before any move.
  function themeFile(source) {
    const notes = [];
    const file = readFile(source, notes);
    if (!file) return { ok: false, notes };
    const g = given(file, notes);
    const t = derive(file.variant, g, file.ladder, file.fix);
    ['ink', 'accent', 'danger'].forEach((k) => {
      const asked = C.parse(file.tokens[k]);
      if (asked && C.css(asked) !== C.css(t[k])) notes.push(`"${k}" ${C.css(asked)} moved to ${C.css(t[k])} to hold its contrast.`);
    });
    const asked = g.accent ? C.css(g.accent) : C.css(t.accent);
    return { ok: true, name: file.name, variant: file.variant, props: props(t), asked, notes };
  }

  function props(t) {
    const rest = t.restShadow.a > 0.002 ? `0 2px 12px ${C.css(t.restShadow)}` : '0 0 0 transparent';
    return {
      '--pill': C.css(t.sheet),
      '--raised': C.css(t.raised),
      '--overlay': C.css(t.overlay),
      '--ink': C.css(t.ink),
      '--ink-dim': C.css(t.inkDim),
      '--ink-faint': C.css(t.inkFaint),
      '--fill': C.css(t.fill),
      '--fill-hover': C.css(t.fillHover),
      '--line': C.css(t.line),
      '--accent': C.css(t.accent),
      '--accent-rgb': C.triplet(t.accent),
      '--on-accent': C.css(t.inkOnAccent),
      '--success': C.css(t.success),
      '--danger': C.css(t.danger),
      '--shadow-rgb': C.triplet(t.shadow),
      '--shadow-strength': (t.shadow.a / 0.55).toFixed(2),
      '--rest-shadow': rest,
    };
  }

  window.IslaSite.themeFile = themeFile;
})();
