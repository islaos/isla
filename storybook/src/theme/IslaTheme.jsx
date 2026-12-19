// The theme every story renders in: Isla's tokens as `--isla-*` variables and in context, on a desk background like the screen behind the island.
import { createContext, useContext, useMemo } from 'react';
import { fonts, themeTokens, tokenVars } from './tokens.js';

const ThemeContext = createContext(null);

// What lies behind the island on each variant: a plain desk, so the pill's
// edges read the way they do over a wallpaper.
const desks = { dark: '#16161b', light: '#d7dae2' };

export function IslaTheme({ variant, children }) {
  const theme = useMemo(() => ({ variant, tokens: themeTokens(variant), fonts }), [variant]);
  const style = {
    ...tokenVars(theme.tokens),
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
