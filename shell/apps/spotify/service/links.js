// Parses Spotify links (spotify: URIs and open.spotify.com URLs) into canonical spotify:<kind>:<id> URIs.
.pragma library

// The Spotify URI a link names: spotify:track:<id> (also the
// spotify://track/<id> and spotify:user:<name>:playlist:<id> forms) or
// https://open.spotify.com/[intl-xx/]track/<id>; "" for anything that
// is not a track, episode, album, playlist, artist or show.
function uriOf(link) {
    const s = String(link).trim();
    const m = /^spotify:(?:\/\/)?([^?#]*)/i.exec(s) || /^https?:\/\/open\.spotify\.com\/(?:intl-[a-z-]+\/)?([^?#]*)/i.exec(s);
    if (!m)
        return "";
    let parts = m[1].split(/[:/]/).filter(p => p !== "");
    if (parts.length >= 4 && parts[0] === "user" && parts[2] === "playlist")
        parts = parts.slice(2);
    const kind = (parts[0] || "").toLowerCase();
    const id = parts[1] || "";
    if (!["track", "episode", "album", "playlist", "artist", "show"].includes(kind) || !/^[A-Za-z0-9]+$/.test(id))
        return "";
    return "spotify:" + kind + ":" + id;
}
