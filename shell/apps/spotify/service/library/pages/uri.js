// Shared bits of the drill-in page loaders.
.pragma library

const ITEMS_QUERY = { limit: 50, additional_types: "episode" };

function uriOf(kind, arg) {
    return arg.uri || "spotify:" + kind + ":" + arg.id;
}
