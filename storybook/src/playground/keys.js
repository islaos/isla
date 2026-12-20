// The playground's shell shortcuts: the real shell's Meta combinations, with an Alt twin for each, since a browser (and most desktops) keep Meta for themselves.

// Each row: what it does, the Meta way, the Alt way, and the action it runs.
export const shortcuts = [
  { keys: 'Meta, tap', alt: 'Alt+L', what: 'Open or close the launcher', action: 'launcher' },
  { keys: 'Meta, double tap', alt: 'Alt+I', what: 'Open or close the hub', action: 'hub' },
  { keys: 'Meta+V', alt: 'Alt+V', what: 'Clipboard history', action: 'clipboard' },
  { keys: 'Meta+C', alt: 'Alt+C', what: 'Control center', action: 'control' },
  { keys: 'Meta+Shift+,', alt: 'Alt+,', what: 'Settings', action: 'settings' },
];

export const inPill = [
  { keys: 'Enter or Space', what: 'Open the hub (rest pill focused)' },
  { keys: '/', what: 'Open the launcher (rest pill focused)' },
];

export const inLayers = [
  { keys: 'Esc', what: 'Close exactly one layer: menu, form or page, app, hub or launcher' },
  { keys: '= : >', what: 'In the launcher: calculator, emoji, clipboard' },
];

// The action a keydown asks for, or null. Uses `code`, so the layout and Alt's special characters do not matter.
export function shortcutOf(e) {
  if (e.ctrlKey || e.isComposing) return null;
  const chord = e.altKey || e.metaKey;
  if (!chord) return null;
  if (e.altKey && !e.metaKey && e.code === 'KeyL') return 'launcher';
  if (e.code === 'KeyI') return 'hub';
  if (e.code === 'KeyV') return 'clipboard';
  if (e.code === 'KeyC') return 'control';
  if (e.code === 'Comma' && (e.altKey || e.shiftKey)) return 'settings';
  return null;
}
