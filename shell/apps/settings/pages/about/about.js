// The About section's rows from facts.sh's lines: each fact's title and its line, or what is missing.
.pragma library
.import "../../../../services/i18n/fill.js" as Sentence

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
        return m <= 1 ? qsTr("just now") : qsTr("%1 min ago").arg(m);
    const h = Math.round(m / 60);
    if (h < 48)
        return qsTr("%1 h ago").arg(h);
    return qsTr("%n day(s) ago", "", Math.round(h / 24));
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
    const name = { nvidia: "NVIDIA", amdgpu: "AMD", i915: "Intel", xe: "Intel", nouveau: "Nouveau" }[driver] ?? driver; // i18n: not text
    return [name + (version ? " " + version : ""), model].filter(s => !!s).join(", ");
}

function generation(f, now) {
    if (!f.generation)
        return qsTr("Not a NixOS system profile");
    if (!f.switched)
        return f.generation;
    return Sentence.fill(qsTr("%1, switched %2"), [f.generation, ago(Number(f.switched), now)]);
}

// nixos-version's date is nixpkgs' commit, the flake.lock input the system
// was built from: the row says what it is.
function nixpkgs(f, now, day) {
    const date = nixpkgsDate(f.nixos);
    if (!date)
        return qsTr("No date from nixos-version");
    return Sentence.fill(qsTr("From %1, %2"), [day(date), ago(date.getTime() / 1000, now)]);
}

// [{ title, sub }] for the page, `now` in ms, `day` formats a Date.
function rows(f, now, day) {
    return [
        { title: qsTr("NixOS generation"), sub: generation(f, now) },
        { title: "nixpkgs", sub: nixpkgs(f, now, day) }, // i18n: not text
        { title: "Hyprland", sub: hyprland(f.hyprland ?? "") || qsTr("Not found") }, // i18n: not text
        { title: "Isla", sub: f.isla || qsTr("Unknown revision") }, // i18n: not text
        { title: "Quickshell", sub: quickshell(f.quickshell) || qsTr("Unknown") }, // i18n: not text
        { title: qsTr("GPU driver"), sub: f.gpu.length > 0 ? f.gpu.map(gpu).join("; ") : qsTr("Not found") }
    ];
}
