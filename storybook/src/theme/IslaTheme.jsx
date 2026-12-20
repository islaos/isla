// The theme every story renders in: Isla's tokens as `--isla-*` variables and in context, on a desk background like the screen behind the island.
import { createContext, useContext, useMemo } from 'react';
import { fonts, themeTokens, tokenVars } from './tokens.js';

const ThemeContext = createContext(null);

// What lies behind the island on each variant: a plain desk, so the pill's
// edges read the way they do over a wallpaper.
const desks = { dark: '#16161b', light: '#d7dae2' };

// Faces the story screens and the kit share, built only from the shell's
// tokens. A chip, keycap, field or secondary button is `fill` (ink at 7 to
// 12%) in dark; in light that reads as a grey smear on `sheet` and `raised`,
// so there it is `overlay`, the clean step above them, with `chipEdge` (the
// `line` hairline, clear in dark) so it still reads on an `overlay` surface.
// A well (the recessed track of a segmented control or switch) is `fill` in
// dark and the opaque `raised` step in light. A mention is `warningTint` in
// dark; in light a lighter wash of `warning`, because 14% of a dark amber is
// khaki. The semantic tints (accent, danger, success, warning, attention) sit
// behind their own ink on avatars, badges, banners and bubbles. In light they
// are opaque washes over `overlay` instead of 12 to 20% alphas, which turn to
// mud on `raised` and drop their ink under 4.5:1 (accent 4.04, danger 3.88);
// the washes keep every ink at 4.7:1 or better on any surface.
// `subOn` and `subOff` are the opacity of a secondary line under a title on a
// lit and an unlit tile (72% and 60% in dark); in light 72% of white on the
// accent is 3.9:1, so they rise to 85% and 72% (4.8:1 and 4.5:1). `offline` dims an offline member row and `faintRow` an up-next
// queue row (50% and 72% in dark); in light they rise to 72% and 88%.
const wash = (c, pct) => `color-mix(in srgb, var(--isla-${c}) ${pct}%, var(--isla-overlay))`;
const faces = {
  dark: { '--isla-subOn': 0.72, '--isla-subOff': 0.6, '--isla-offline': 0.5, '--isla-faintRow': 0.72, '--isla-chip': 'var(--isla-fill)', '--isla-chipEdge': 'transparent', '--isla-well': 'var(--isla-fill)', '--isla-mention': 'var(--isla-warningTint)' },
  light: { '--isla-subOn': 0.85, '--isla-subOff': 0.72, '--isla-offline': 0.72, '--isla-faintRow': 0.88, '--isla-chip': 'var(--isla-overlay)', '--isla-chipEdge': 'var(--isla-line)', '--isla-well': 'var(--isla-raised)', '--isla-mention': wash('warning', 8), '--isla-accentTint': wash('accent', 10), '--isla-dangerTint': wash('danger', 9), '--isla-successTint': wash('success', 10), '--isla-warningTint': wash('warning', 10), '--isla-attentionTint': wash('attention', 13) },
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
