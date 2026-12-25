// Fictional people, groups and helpers the four chat apps share, so the same friends turn up across WhatsApp, Telegram, Slack and Discord (the site is public: no real names, no real brands).

export const me = 'Alex Rivera';

export const people = {
  marina: 'Marina Costa',
  theo: 'Theo Lindqvist',
  priya: 'Priya Natarajan',
  jonas: 'Jonas Weber',
  aiko: 'Aiko Tanaka',
  rafael: 'Rafael Moura',
  nadia: 'Nadia Haddad',
  sam: 'Sam Okafor',
  clara: 'Clara Brandt',
  lucas: 'Lucas Ferraz',
  ines: 'Inês Duarte',
  omar: 'Omar Siddiqui',
};

// A message: `from` a person's name or 'me'; the rest is optional.
export const msg = (id, from, text, time, more = {}) => ({ id, from, text, time, ...more });

// Display names: 'me' reads as `self` (You in bubbles, the name in a flat thread).
export const nameOf =
  (self = me) =>
  (from) =>
    from === 'me' ? self : from;
