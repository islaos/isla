// The flows of single features, run after the shell's basic ones.
import { cameraFlow } from "./camera.mjs";
import { homeFlow } from "./home.mjs";
import { pluginFlow } from "./plugins.mjs";

export const FEATURE_FLOWS = [cameraFlow, pluginFlow, homeFlow];
