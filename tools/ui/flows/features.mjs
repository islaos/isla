// The flows of single features, run after the shell's basic ones.
import { cameraFlow } from "./camera.mjs";
import { expandedFlow, hoverFlow } from "./expanded.mjs";
import { homeFlow } from "./home.mjs";
import { notificationFlow } from "./notifications.mjs";
import { pluginFlow } from "./plugins.mjs";
import { scrollbarFlow } from "./scrollbar.mjs";

export const FEATURE_FLOWS = [
  hoverFlow,
  notificationFlow,
  cameraFlow,
  expandedFlow,
  pluginFlow,
  scrollbarFlow,
  homeFlow,
];
