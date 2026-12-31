// The sign-in helper's fixed sentences (setup/spotify_auth.py), translated when they are raised.
.pragma library

const FIXED = [
    QT_TR_NOOP("Sign-in timed out; start again from Isla"),
    QT_TR_NOOP("The browser returned an unexpected sign-in state; start again"),
    QT_TR_NOOP("Spotify sign-in was cancelled"),
    QT_TR_NOOP("Spotify answered without the expected tokens"),
];
const UNREACHED = "Could not reach Spotify: "; // i18n: not text

// Any other message (Spotify's own, a port in use) is shown as it comes.
function shown(message) {
    if (FIXED.indexOf(message) >= 0) return qsTr(message);
    if (message.indexOf(UNREACHED) !== 0) return message;
    return qsTr("Could not reach Spotify: %1").arg(message.substring(UNREACHED.length));
}
