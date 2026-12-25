/* Music only: the page streams every song as audio (never a video) and prefers the song version of a track. */

// YouTube Music builds each track's player request from its own Redux
// store: with `player.audioOnly` set it asks for `audio_only=1`, and the
// player then streams the audio format alone (opus, no video track; the
// <video> stays 0x0), even for a music video. Nothing in the page sets
// that flag, so it is set here as soon as the store exists, and kept
// set. `queue.playbackContentMode` ATV_PREFERRED is the Song side of
// the Song/Video switch: a track with a song counterpart plays that.
// A track that was already streaming video when this ran (a cold load
// of a /watch link, or a run after the page started) is loaded again
// in place, from where it was, as audio. The video stays hidden by the
// stylesheet in every case (now-playing.css), ads included. Uses
// store.js's whenStore and the app's core.js `listen` and `cleanups`.

let audioStore = null;

// Sets the store's audio-only flag and the Song mode when either moved.
const keepAudioOnly = (store) => {
    const state = store.getState();
    if (!state?.player || !state.queue) return;
    if (!state.player.audioOnly) store.dispatch({ type: "SET_AUDIO_ONLY", payload: true });
    if (state.queue.playbackContentMode === "OMV_PREFERRED")
        store.dispatch({ type: "SET_PLAYBACK_CONTENT_MODE", payload: "ATV_PREFERRED" });
};

// Keeps the flags set from now on (a dispatch inside a listener notifies
// the listeners again: `keeping` stops the loop), and clears audio-only
// when disposed; the next run sets it again.
const holdAudioOnly = (store) => {
    let keeping = false;
    const keep = () => {
        if (keeping) return;
        keeping = true;
        try {
            keepAudioOnly(store);
        } finally {
            keeping = false;
        }
    };
    audioStore = store;
    keep();
    const unsubscribe = store.subscribe(keep);
    cleanups.push(() => {
        unsubscribe();
        if (store.getState()?.player?.audioOnly) store.dispatch({ type: "SET_AUDIO_ONLY", payload: false });
        audioStore = null;
    });
};

// Loads the current track again, from where it is, as audio: the same
// player request the app would build, with audio_only. Once per track
// and only while it streams video, so an ad (video, hidden) passes; a
// track that still brings video after that (no audio-only format) is
// held at the lowest quality, unseen anyway.
let reloadedId = "";

const reloadAsAudio = () => {
    const player = document.getElementById("movie_player");
    const video = player?.querySelector("video");
    if (
        !audioStore ||
        !video ||
        video.videoWidth === 0 ||
        player.classList.contains("ad-showing") ||
        audioStore.getState().player.adPlaying
    )
        return;
    const data = player.getVideoData?.();
    if (!data?.video_id) return;
    if (data.video_id === reloadedId) {
        player.setPlaybackQualityRange?.("tiny", "tiny");
        return;
    }
    reloadedId = data.video_id;
    const vars = {
        video_id: data.video_id,
        start: player.getCurrentTime(),
        external_list: true,
        suppress_creator_endscreen: true,
        audio_only: "1",
    };
    const list = new URLSearchParams(location.search).get("list");
    if (list) vars.list = list;
    player.loadVideoByPlayerVars(vars);
};

// A video frame size arriving means a video stream: media events do not
// bubble, so the capture phase on the document sees them.
listen(
    document,
    "resize",
    (event) => {
        if (event.target instanceof HTMLVideoElement) reloadAsAudio();
    },
    true
);

whenStore((store) => {
    holdAudioOnly(store);
    reloadAsAudio();
});
