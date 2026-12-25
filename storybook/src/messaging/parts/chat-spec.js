// The chat family's numbers: panel sizes per app, the list card, rows, bubbles, flat messages, composer, reactions and motion, each tied to its shell source or marked proposed in DESIGN.md.

// WebAppView.qml: the page sits 10 px inside the island, radius 28. Base
// sizes are each app's View.qml baseWidth and baseHeight; `zoom` is the
// page zoom the stories render at (WebAppView picks max(minWidth /
// baseWidth, outputHeight / 1440), so 1 on a 1440 p output).
export const panels = {
  whatsapp: { w: 900, h: 620, zoom: 1, list: 276, gap: 6 },
  telegram: { w: 960, h: 660, zoom: 1, list: 300, gap: 6 },
  discord: { w: 1100, h: 720, zoom: 0.88, list: 232, gap: 6, rail: 72, members: 220 },
  // slack-final SPEC: page 1160 x 766 plus Isla's 48 px workspace rail.
  slack: { w: 1208, h: 766, zoom: 0.8, list: 280, gap: 8, rail: 48, tabs: 56, top: 40, sheet: 400 },
};

export const frameSpec = { inset: 10, radius: 28, card: 22, delays: { list: 120, chat: 170, extra: 220 } };

// The body the island opens to for `app`, in screen px.
export function panelBody(app) {
  const p = panels[app];
  return { w: Math.round(p.w * p.zoom + 2 * frameSpec.inset), h: Math.round(p.h * p.zoom + 2 * frameSpec.inset) };
}

// A chat row: 64 high, a 44 avatar at 10, title 15 over a 13 preview,
// time 12, badge 20 (header.css .isla-badge); radius 16 (proposed).
export const rowSpec = { height: 64, avatar: 44, padX: 10, gap: 12, title: 15, preview: 13, time: 12, radius: 16 };

// Bubbles (palette.css): incoming `raised`, outgoing `accentTint`; radius
// 18 with the tail corner 6, 14 px text in 20 px lines, meta 11 (proposed).
export const bubbleSpec = {
  radius: 18,
  tail: 6,
  padX: 12,
  padY: 7,
  text: 14,
  line: 20,
  meta: 11,
  maxWidth: 0.68,
  gap: 2,
  groupGap: 10,
};

// Flat messages (Slack, Discord): avatar 36 radius 10 (slack-final
// SPEC.md), sender 15 bold, text 15 / 1.45, gutter 7 20 7 18.
export const flatSpec = {
  avatar: 36,
  radius: 10,
  round: 40,
  sender: 15,
  text: 15,
  line: 1.45,
  pad: '7px 20px 7px 18px',
  gap: 12,
};

// The composer: 44 high on `input`, radius 22 (Telegram's 20 and
// Discord's 18 rounded to the field's half height, proposed); 34 buttons.
export const composerSpec = { height: 44, radius: 22, button: 34, text: 14, gap: 6 };

// Reactions: 24 high chips radius 12, own in the accent tint; the pop is
// slack-final SPEC.md's 0.6, 1.12, 1 over 320 ms.
export const reactionSpec = { height: 24, radius: 12, font: 12, popMs: 320, pop: [0.6, 1.12, 1] };

// The hover toolbar: overlay, radius 14, 30 px buttons radius 10.
export const hoverBarSpec = { radius: 14, button: 30, buttonRadius: 10, pad: 3 };

// Motion in story time: a sent message rises 8 px over 220 ms; typing dots
// cycle 1.2 s; a reply quote slides in 180 ms (proposed).
export const chatMotion = { sendMs: 220, rise: 8, typingPeriod: 1.2, quoteMs: 180, foldMs: 240 };
