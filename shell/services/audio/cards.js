// PipeWire's sound cards from pw-dump's JSON: each audio device with its profiles (those not unavailable, plus the one in use) and the profile in use; the rate a running output plays at; and the forced rate from pw-metadata's settings.
.pragma library

// [{ id, description, profiles: [{ index, description }], current }]
function parse(text) {
    let all = [];
    try {
        all = JSON.parse(text);
    } catch (e) {
        return [];
    }
    return (Array.isArray(all) ? all : []).filter(o => o.type === "PipeWire:Interface:Device" && o.info?.props?.["media.class"] === "Audio/Device").map(o => {
        const params = o.info.params ?? {};
        const current = (params.Profile ?? [])[0]?.index ?? -1;
        const profiles = (params.EnumProfile ?? []).filter(p => p.available !== "no" || p.index === current).map(p => ({
                    index: p.index,
                    description: p.description || p.name || "Profile " + p.index
                }));
        return {
            id: o.id,
            description: o.info.props["device.description"] || o.info.props["device.nick"] || o.info.props["device.name"] || "Sound card",
            profiles: profiles,
            current: current
        };
    }).filter(c => c.profiles.length > 0);
}

// The rate the graph runs at: the negotiated format of a running output
// (an Audio/Sink node in state "running"), 0 while nothing plays.
function runningRate(text) {
    let all = [];
    try {
        all = JSON.parse(text);
    } catch (e) {
        return 0;
    }
    for (const o of Array.isArray(all) ? all : []) {
        if (o.type !== "PipeWire:Interface:Node" || o.info?.state !== "running" || o.info?.props?.["media.class"] !== "Audio/Sink")
            continue;
        const rate = (o.info.params?.Format ?? [])[0]?.rate;
        if (typeof rate === "number" && rate > 0)
            return rate;
    }
    return 0;
}

function profileName(card) {
    return card.profiles.find(p => p.index === card.current)?.description ?? "No profile";
}

// `pw-metadata -n settings` lines ("update: id:0 key:'clock.rate'
// value:'48000' type:''") into { force: 0 or a rate, rate }; `rate` is
// the configured default, not what runs (runningRate).
function rates(text) {
    const value = key => {
        const m = text.match(new RegExp("key:'" + key.replace(/\./g, "\\.") + "' value:'([^']*)'"));
        return m ? Number(m[1]) || 0 : 0;
    };
    return {
        force: value("clock.force-rate"),
        rate: value("clock.rate")
    };
}

// "48 kHz", "44.1 kHz".
function khz(rate) {
    return (Math.round(rate / 100) / 10) + " kHz";
}
