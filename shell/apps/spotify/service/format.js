// Display helpers for Spotify API objects: times, image picks, artist lines and the player's track shape.
.pragma library

function formatTime(ms) {
    const total = Math.max(0, Math.floor(ms / 1000));
    const h = Math.floor(total / 3600);
    const m = Math.floor(total / 60) % 60;
    const s = String(total % 60).padStart(2, "0");
    return h > 0 ? h + ":" + String(m).padStart(2, "0") + ":" + s : m + ":" + s;
}

// The url of the smallest image at least `size` wide, else the first one.
function imageOf(list, size) {
    if (!list || list.length === 0)
        return "";
    let best = list[0];
    for (const img of list)
        if (img.width && img.width >= size && (!best.width || img.width < best.width))
            best = img;
    return best.url || "";
}

function artistsOf(item) {
    if (item.artists)
        return item.artists.map(a => a.name).join(", ");
    if (item.show)
        return item.show.name;
    return "";
}

// The player's `track`: { uri, id, title, artists, album, albumUri,
// albumId, artistUri, image, durationMs }, or null for no item.
function normalizeItem(item) {
    if (!item)
        return null;
    const album = item.album || null;
    return {
        uri: item.uri,
        id: item.id,
        title: item.name,
        artists: artistsOf(item),
        album: album ? album.name : (item.show ? item.show.name : ""),
        albumUri: album ? album.uri : "",
        albumId: album ? album.id : "",
        artistUri: item.artists && item.artists.length > 0 ? item.artists[0].uri : "",
        image: imageOf(album ? album.images : item.images, 300),
        durationMs: item.duration_ms || 0
    };
}

// The `device` of the player state: { id, name, type, volume, supportsVolume }.
function normalizeDevice(d) {
    return d ? {
        id: d.id,
        name: d.name,
        type: d.type,
        volume: d.volume_percent || 0,
        supportsVolume: d.supports_volume !== false
    } : null;
}
