// Dev IPC for the Displays' resolutions (isladevmodes): fake a monitor's availableModes, make and model, which the sandbox's headless outputs leave nearly empty, and read back what the island sees.
import QtQuick
import Quickshell.Io
import qs.services.display
import qs.services.monitors

// set(name, modes, model)  modes comma separated as hyprctl lists them,
//                   preferred first ("2560x1440@60.00Hz,1920x1080@60.00Hz");
//                   model the EDID's make and model ("AOC Q27G2SG4"),
//                   "" for a monitor whose EDID was not read; modes ""
//                   drops the fake, so the monitor's own come back
// state()           JSON: per monitor its mode, scale, position, the
//                   resolutions and rates the Displays offer, and `lost`
// Hyprland still takes any mode on a headless output, so a resolution
// picked from the fake list really applies, and reverts.
IpcHandler {
    target: "isladevmodes"

    function set(name: string, modes: string, model: string): string {
        const next = Object.assign({}, Screens.forcedModes);
        const words = model.split(" ");
        if (modes === "")
            delete next[name];
        else
            next[name] = {
                availableModes: modes.split(","),
                make: model === "" ? "" : words[0],
                model: words.slice(1).join(" ")
            };
        Screens.forcedModes = next;
        MonitorConfig.refresh();
        return "ok";
    }

    function state(): string {
        return JSON.stringify(MonitorConfig.monitors.map(m => ({
                    name: m.name,
                    mode: m.width + "x" + m.height + "@" + m.refreshRate,
                    scale: m.scale,
                    at: m.x + "x" + m.y,
                    resolutions: MonitorConfig.resolutions(m.name).map(r => r.key + (r.native ? "*" : "")),
                    rates: MonitorConfig.rates(m.name),
                    lost: Screens.list.find(s => s.name === m.name)?.lost ?? "",
                    pending: MonitorConfig.pending,
                    left: MonitorConfig.left
                })));
    }
}
