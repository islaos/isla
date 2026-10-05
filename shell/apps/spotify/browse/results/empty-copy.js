// Empty and error copy for each browser page kind: a title line and a hint line.
.pragma library

function title(p, query) {
    if (!p)
        return "";
    if (p.error !== "")
        return "Couldn\u2019t load this list";
    return {
        recent: "Start typing to search Spotify",
        search: "No results for \u201c" + query + "\u201d",
        playlists: "No playlists yet",
        liked: "No liked songs yet",
        queue: "The queue is empty",
        devices: "No devices online",
        playlist: "This playlist is empty",
        album: "This album has no playable songs",
        artist: "No albums from this artist"
    }[p.kind] || "";
}

function hint(p) {
    if (!p)
        return "";
    if (p.error !== "")
        return p.error + " Press Enter to try again.";
    return {
        recent: "Songs you played recently show up here.",
        search: "Check the spelling, or try an artist or album name.",
        playlists: "Playlists you make or follow in Spotify show up here.",
        liked: "Save songs with the heart in the player and they show up here.",
        queue: "Play something, or press Shift Enter on a song to queue it.",
        devices: "Start spotifyd, or open Spotify on a phone or speaker.",
        playlist: "Add songs to it in Spotify.",
        album: "Spotify may not offer it in your country.",
        artist: "Try playing the artist from search instead."
    }[p.kind] || "";
}
