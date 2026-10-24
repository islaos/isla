// The About section's rows from facts.sh's lines: each fact's title and its line, or what is missing.
.pragma library

function read(text) {
    const facts = { gpu: [] };
    for (const line of text.split("\n")) {
        const tab = line.indexOf("\t");
        if (tab < 0)
            continue;
        const key = line.slice(0, tab);
        const value = line.slice(tab + 1).trim();
        if (key === "gpu")
            facts.gpu.push(value);
        else
            facts[key] = value;
    }
    return facts;
}

// "2 h ago", "6 days ago", from seconds since the epoch and now (ms).
function ago(seconds, now) {
    const m = Math.max(0, Math.round((now / 1000 - seconds) / 60));
    if (m < 60)
        return m <= 1 ? "just now" : m + " min ago";
    const h = Math.round(m / 60);
    if (h < 48)
        return h + " h ago";
    return Math.round(h / 24) + " days ago";
}

// nixos-version's "25.11.20251020.abc1234 (Xantusia)": the nixpkgs date.
function nixpkgsDate(version) {
    const m = (version ?? "").match(/\.(\d{4})(\d{2})(\d{2})\./);
    return m ? new Date(Number(m[1]), Number(m[2]) - 1, Number(m[3])) : null;
}

function hyprland(json) {
    try {
        const v = JSON.parse(json);
        return (v.tag ?? v.version ?? "").replace(/^v/, "") + (v.commit ? ", " + v.commit.slice(0, 7) : "");
    } catch (e) {
        return "";
    }
}

// "quickshell 0.2.0, revision abc" into "0.2.0, revision abc".
function quickshell(line) {
    return (line ?? "").replace(/^quickshell\s*/i, "");
}

// "nvidia|580.95.05|NVIDIA GeForce RTX 3060 Ti" into its line.
function gpu(entry) {
    const [driver, version, model] = entry.split("|");
    const name = { nvidia: "NVIDIA", amdgpu: "AMD", i915: "Intel", xe: "Intel", nouveau: "Nouveau" }[driver] ?? driver;
    return [name + (version ? " " + version : ""), model].filter(s => !!s).join(", ");
}

// [{ title, sub }] for the page, `now` in ms, `day` formats a Date.
function rows(f, now, day) {
    const date = nixpkgsDate(f.nixos);
    return [
        { title: "NixOS generation", sub: f.generation ? f.generation + (f.switched ? ", switched " + ago(Number(f.switched), now) : "") : "Not a NixOS system profile" },
        // nixos-version's date is nixpkgs' commit, the flake.lock input the
        // system was built from: the row says what it is.
        { title: "nixpkgs", sub: date ? "From " + day(date) + ", " + ago(date.getTime() / 1000, now) : "No date from nixos-version" },
        { title: "Hyprland", sub: hyprland(f.hyprland ?? "") || "Not found" },
        { title: "Isla", sub: f.isla || "Unknown revision" },
        { title: "Quickshell", sub: quickshell(f.quickshell) || "Unknown" },
        { title: "GPU driver", sub: f.gpu.length > 0 ? f.gpu.map(gpu).join("; ") : "Not found" }
    ];
}
