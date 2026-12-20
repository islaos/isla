// The theme every story renders in: Isla's tokens as `--isla-*` variables and in context, on a desk background like the screen behind the island.
import { createContext, useContext, useMemo } from 'react';
import { fonts, themeTokens, tokenVars } from './tokens.js';

const ThemeContext = createContext(null);

// What lies behind the island on each variant: a plain desk, so the pill's
// edges read the way they do over a wallpaper.
const desks = { dark: '#16161b', light: '#d7dae2' };

// Two faces the story screens share, built only from the shell's tokens. A
// chip, keycap or field is `fill` (ink at 7 to 12%) in dark; in light that
// reads as a grey smear on `sheet` and `raised`, so there it is `overlay`,
// the clean step above them. A mention is `warningTint` in dark; in light a
// lighter wash of `warning`, because 14% of a dark amber is khaki.
const faces = {
  dark: { '--isla-chip': 'var(--isla-fill)', '--isla-mention': 'var(--isla-warningTint)' },
  light: { '--isla-chip': 'var(--isla-overlay)', '--isla-mention': 'color-mix(in srgb, var(--isla-warning) 8%, var(--isla-overlay))' },
};

export function IslaTheme({ variant, children }) {
  const theme = useMemo(() => ({ variant, tokens: themeTokens(variant), fonts }), [variant]);
  const style = {
    ...tokenVars(theme.tokens),
    ...faces[variant],
    '--isla-font': `"${fonts.font}", "TeX Gyre Heros", Helvetica, Arial, sans-serif`,
    '--isla-mono': `"${fonts.mono}", ui-monospace, monospace`,
    '--isla-desk': desks[variant],
    fontFamily: 'var(--isla-font)',
    color: 'var(--isla-ink)',
    background: 'var(--isla-desk)',
    flex: 1,
    position: 'relative',
    overflow: 'hidden',
  };
  return (
    <ThemeContext.Provider value={theme}>
      <div style={style}>{children}</div>
    </ThemeContext.Provider>
  );
}

// {variant, tokens, fonts} of the story's theme.
export function useIslaTheme() {
  return useContext(ThemeContext);
}
