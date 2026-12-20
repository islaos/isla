// The theme every story renders in: Isla's tokens as `--isla-*` variables and in context, on a desk background like the screen behind the island.
import { createContext, useContext, useMemo } from 'react';
import { fonts, themeTokens, tokenVars } from './tokens.js';

const ThemeContext = createContext(null);

// What lies behind the island on each variant: a plain desk, so the pill's
// edges read the way they do over a wallpaper.
const desks = { dark: '#16161b', light: '#d7dae2' };

// Chip, chipEdge, well, mention and the light tints are tokens of the shell
// (derive.js decides them: in light a chip is `overlay` with a `line` hairline,
// a well is `raised`, a mention and each semantic tint a wash over `overlay`,
// so every ink keeps 4.7:1 on any surface), so they arrive with the others in
// `themeTokens`. Only the opacities below belong to the stories.
// `subOn` and `subOff` are the opacity of a secondary line under a title on a
// lit and an unlit tile (72% and 60% in dark); in light 72% of white on the
// accent is 3.9:1, so they rise to 85% and 72% (4.8:1 and 4.5:1). `offline`
// dims an offline member row and `faintRow` an up-next queue row (50% and 72%
// in dark); in light they rise to 72% and 88%.
const faces = {
  dark: { '--isla-subOn': 0.72, '--isla-subOff': 0.6, '--isla-offline': 0.5, '--isla-faintRow': 0.72 },
  light: { '--isla-subOn': 0.85, '--isla-subOff': 0.72, '--isla-offline': 0.72, '--isla-faintRow': 0.88 },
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
