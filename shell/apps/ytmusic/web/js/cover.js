/* The playing song's cover at its largest, as --isla-cover on <html>, for the now playing page and its glow. */

// Read off the store the app plays from (store.js's watchStore): the
// player response's largest thumbnail, which is the album's square cover
// for a song and the video's 16:9 still for a music video with no song
// version (cropped square by the stylesheet). Google's image server
// sizes a cover by its URL (=w120-h120...), so the size is raised to
// what the page shows at its largest; YouTube's stills are taken as
// they come (hq720, no letterbox bars). The now playing page draws it
// (now-playing.css) in place of the video area. Uses `cleanups`.

const coverSize = 1200;

// The largest thumbnail of the playing track, sized up when it can be.
const coverOf = state => {
    const thumbs = state?.player?.playerResponse?.videoDetails?.thumbnail?.thumbnails ?? [];
    const best = thumbs.reduce((a, b) => (b.width ?? 0) * (b.height ?? 0) > (a?.width ?? 0) * (a?.height ?? 0) ? b : a, null);
    if (!best?.url)
        return "";
    return best.url.replace(/=w\d+-h\d+(-[^/?#]*)?$/, `=w${coverSize}-h${coverSize}-l90-rj`);
};

let coverShown = "";

const showCover = url => {
    if (url === coverShown)
        return;
    coverShown = url;
    // The site's own look draws its own cover; only media-art reads this.
    if (window.__islaOriginal)
        return;
    const root = document.documentElement;
    if (url)
        root.style.setProperty("--isla-cover", `url(${JSON.stringify(url)})`);
    else
        root.style.removeProperty("--isla-cover");
};
cleanups.push(() => showCover(""));

watchStore(state => showCover(coverOf(state)));
