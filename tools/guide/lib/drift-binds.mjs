// The binds drift-check.mjs reads: every Lua `hl.bind(...)` line as a normalized combo.

export const BIND_FILES = ["modules/hyprland.lua", "modules/home.nix", "modules/lock/default.nix"];

const MOD_ORDER = ["SUPER", "CTRL", "ALT", "SHIFT"];

// "$mainMod SHIFT" and "D" as "SUPER SHIFT, D".
export function combo(mods, key) {
    const set = mods.replace(/\$mainMod/g, "SUPER").toUpperCase().split(/\s+/).filter(m => m !== "");
    set.sort((a, b) => MOD_ORDER.indexOf(a) - MOD_ORDER.indexOf(b));
    return set.join(" ") + ", " + key.trim();
}

// Every Lua `hl.bind(...)` line: { combo, where }.
export function binds(read) {
    const out = [];
    for (const file of BIND_FILES) {
        read(file).split("\n").forEach((line, i) => {
            const m = line.match(/hl\.bind\(\s*(mainMod\s*\.\.\s*)?["']([^"']+)["']\s*,/);
            if (!m)
                return;
            const raw = (m[1] ? "SUPER" : "") + m[2];
            const parts = raw.split("+").map(s => s.trim()).filter(s => s !== "");
            const key = parts.pop() ?? "";
            const mods = parts.length === 0 && key === "Super_L" ? "SUPER" : parts.join(" ");
            out.push({ combo: combo(mods, key), where: file + ":" + (i + 1) });
        });
    }
    return out;
}
