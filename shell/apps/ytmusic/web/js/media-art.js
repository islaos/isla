/* The song's square cover as the artwork the page hands the system's media controls (MPRIS), instead of a 16:9 video still. */

// Chromium sends navigator.mediaSession.metadata to MPRIS, and YouTube
// Music fills its artwork with the video's still (mqdefault, 320x180)
// even for a song, whose real cover is a square on Google's image server
// (cover.js's coverShown, googleusercontent). Whenever the page sets the
// metadata, and when the cover arrives after it, the artwork becomes that
// cover; the title, artist and album stay the page's. A music video with
// no song version keeps the page's still, and so does metadata for a
// track the store has not reached yet (its title is not the store's).
// The page's own setter is shadowed on the navigator's instance, and the
// shadow removed on dispose. Uses cover.js's coverShown and coverSize,
// store.js's islaStore and watchStore, and `cleanups`.

const session = navigator.mediaSession;
const metadataProp = Object.getOwnPropertyDescriptor(MediaSession.prototype, "metadata");

// The square cover of the track titled `title`, if the store is on it.
const squareCover = title => {
    const playing = islaStore()?.getState()?.player?.playerResponse?.videoDetails?.title;
    return playing === title && /\.googleusercontent\.com\//.test(coverShown) ? coverShown : "";
};

// The page's metadata with the square cover, or as it is without one.
const withCover = meta => {
    const cover = meta ? squareCover(meta.title) : "";
    if (!cover || meta.artwork.some(art => art.src === cover))
        return meta;
    return new MediaMetadata({
        title: meta.title,
        artist: meta.artist,
        album: meta.album,
        artwork: [{ src: cover, sizes: `${coverSize}x${coverSize}`, type: "image/jpeg" }]
    });
};

Object.defineProperty(session, "metadata", {
    configurable: true,
    get: () => metadataProp.get.call(session),
    set: meta => metadataProp.set.call(session, withCover(meta))
});
cleanups.push(() => delete session.metadata);

// The cover can land after the page set the metadata for the track.
watchStore(() => {
    const meta = metadataProp.get.call(session);
    const next = withCover(meta);
    if (next !== meta)
        metadataProp.set.call(session, next);
});
