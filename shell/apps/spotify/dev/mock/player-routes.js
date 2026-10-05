// Mock Spotify /me/player/* endpoints: state reads, transfer and commands.
.pragma library
.import "catalog.js" as Catalog
.import "responses.js" as Responses
.import "player-state.js" as PlayerState

function recentlyPlayed(query) {
    return Responses.page(Catalog.recent, query, "/me/player/recently-played", function (t) {
        return { track: t, played_at: "2026-10-03T21:00:00Z" };
    });
}

// Reads that never need a device, or null when `path` is a command.
function read(method, path, query, body) {
    if (path === "/me/player/devices")
        return Responses.ok({ devices: PlayerState.scenarioIs("noDevice") ? [] : PlayerState.devices });
    if (path === "/me/player" && method === "PUT")
        return PlayerState.transfer(body);
    if (path === "/me/player" || path === "/me/player/currently-playing")
        return PlayerState.snapshot();
    if (path === "/me/player/queue" && method === "GET")
        return PlayerState.queueView();
    if (path === "/me/player/recently-played")
        return recentlyPlayed(query);
    return null;
}

// Commands on the target device: play, or one of PlayerState.commands.
function command(path, query, body) {
    var device = PlayerState.commandDevice(query.device_id);
    if (!device)
        return Responses.error(404, "Player command failed: No active device found", "NO_ACTIVE_DEVICE");
    if (path === "/me/player/play")
        return PlayerState.play(body);
    PlayerState.freeze();
    var name = path.indexOf("/me/player/") === 0 ? path.slice("/me/player/".length) : "";
    if (!Object.prototype.hasOwnProperty.call(PlayerState.commands, name))
        return Responses.error(404, "Service not found");
    PlayerState.commands[name](query, device);
    return Responses.noContent();
}

// Every path starting with /me/player.
function handle(method, path, query, body) {
    if (method !== "GET" && PlayerState.scenarioIs("premium"))
        return Responses.error(403, "Player command failed: Premium required", "PREMIUM_REQUIRED");
    return read(method, path, query, body) || command(path, query, body);
}
