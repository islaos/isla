// The mock store's named situations: store fields each scenario sets over a fresh store.
.pragma library

// Named situations, each from a fresh store (the old names keep working).
var scenarios = {
    playing: {},
    paused: { isPlaying: false },
    idle: { active: "" },
    noDevice: { devices: [], active: "" },
    premium: { premium: false },
    nothing: { track: null, isPlaying: false, progressMs: 0 },
    episode: { track: "varanda-112", progressMs: 1234000, context: "spotify:show:varanda" },
    connecting: { stateKnown: false },
    offline: { online: false },
    rateLimited: { rateLimited: true },
    expired: { authReason: "expired", auth: "signedOut" },
    remote: { active: "phone" },
};
