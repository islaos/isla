// The explorer's tiers: which features play for real (try) and which as a short scripted preview (watch); every other feature is its map row alone.
// The ids are features.js's own. build.sh fails when an id here is no longer
// a feature; a feature missing here is shown with its line and keys only.
// The views (views/) and steps (scripts/) register under the same ids.
(function () {
  'use strict';

  window.IslaExplorer.TIERS = {
    // Tier A: what sells it, each a live view on the desk.
    try: [
      'panel', 'glances', 'notifications', 'launcher', 'calculator', 'emoji',
      'clipboard', 'capture', 'control', 'dark', 'wallpaper', 'shaders',
      'overview', 'files', 'viewer', 'spotify', 'whatsapp', 'features',
    ],
    // Tier B: a few steps on the same desk, then Replay.
    watch: [
      'calendar', 'meeting', 'slack', 'settings', 'shot-monitor', 'shot-window',
      'record-region', 'record-monitor', 'annotate', 'color', 'text', 'switcher',
      'appearance', 'sound', 'network', 'bluetooth', 'display', 'media-keys',
      'night', 'power-mode', 'game', 'inuse', 'system', 'nixos',
      'polkit', 'lock', 'logout', 'reboot', 'poweroff', 'dnd',
      'timer', 'weather', 'media', 'lyrics', 'agents', 'bubbles',
      'quick-actions', 'edit',
    ],
  };
})();
