// Isla's theme tokens as CSS colors, resolved by the shell's own theme code (builtins, resolve, derive) on its default palette.
import * as Builtins from '@shell/services/theme/builtins.js';
import * as Color from '@shell/services/theme/color.js';
import * as Resolve from '@shell/services/theme/resolve.js';
import fonts from 'virtual:isla-fonts';
import palette from 'virtual:isla-palette';

export { fonts, palette };

// The built-in theme of `variant` ("dark" or "light"), as ThemeRegistry
// resolves it before any user theme or colors.json: {name: css color}.
export function themeTokens(variant) {
  const entries = Builtins.all(palette);
  const entry = Resolve.find(entries, variant, variant);
  const resolved = Resolve.resolve(entries, entry, palette, []);
  return Object.fromEntries(Object.entries(resolved.tokens).map(([name, c]) => [name, Color.css(c)]));
}

// The tokens as CSS custom properties (`--isla-sheet`, ...) for a style.
export function tokenVars(tokens) {
  return Object.fromEntries(Object.entries(tokens).map(([name, css]) => [`--isla-${name}`, css]));
}
