// The stories with golden shots: the ones the shell states line up with, plus the Kit and key app views.
import { STATES } from "./states.mjs";

const EXTRA = [
  "isla-pill--media",
  "shell-closed--media",
  "shell-hub--do-not-disturb",
  "notifications-banner--banner",
  "notifications-history--panel",
  "settings-control-center--front",
  "kit-button--variants",
  "apps-calendar-app--agenda",
  "apps-files-browser--grid",
  "apps-spotify-now-playing--playing",
];

export const SNAPSHOTS = [...new Set([...STATES.map((s) => s.story).filter(Boolean), ...EXTRA])];
