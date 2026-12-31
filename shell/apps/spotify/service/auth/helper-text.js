// The sign-in helper's fixed sentences (setup/spotify_auth.py) and the text shown for each, translated when they are raised.
.pragma library

const FIXED = [
    // i18n: not text
    ["Sign-in timed out; start again from Isla", QT_TRID_NOOP("spotify.helperText.signInTimedOutStart")],
    [
        "The browser returned an unexpected sign-in state; start again", // i18n: not text
        QT_TRID_NOOP("spotify.helperText.theBrowserReturnedAnUnexpected"),
    ],
    ["Spotify sign-in was cancelled", QT_TRID_NOOP("spotify.helperText.spotifySignInWasCancelled")], // i18n: not text
    [
        "Spotify answered without the expected tokens", // i18n: not text
        QT_TRID_NOOP("spotify.helperText.spotifyAnsweredWithoutTheExpected"),
    ],
];
const UNREACHED = "Could not reach Spotify: "; // i18n: not text

// Any other message (Spotify's own, a port in use) is shown as it comes.
function shown(message) {
    const fixed = FIXED.find((pair) => pair[0] === message);
    if (fixed) return qsTrId(fixed[1]);
    if (message.indexOf(UNREACHED) !== 0) return message;
    return qsTrId("spotify.helperText.couldNotReachSpotify").arg(message.substring(UNREACHED.length));
}
