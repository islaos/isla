// A calendar's colour as theme tokens: its ink (the bar, the dot) and its tint (the block's face), from one of the five tone tokens.
export const toneOf = (tone = 'accent') => ({ ink: `var(--isla-${tone})`, tint: `var(--isla-${tone}Tint)` });
