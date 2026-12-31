// Pure helpers of the Spotify Web API transport: URL splitting, error text and the XMLHttpRequest call.
.pragma library

function splitUrl(base, url) {
    let rest = url.indexOf(base) === 0 ? url.substring(base.length) : url;
    const query = {};
    const at = rest.indexOf("?");
    if (at >= 0) {
        for (const pair of rest.substring(at + 1).split("&")) {
            if (pair === "") continue;
            const eq = pair.indexOf("=");
            query[decodeURIComponent(pair.substring(0, eq))] = decodeURIComponent(
                pair.substring(eq + 1).replace(/\+/g, " ")
            );
        }
        rest = rest.substring(0, at);
    }
    return { path: rest, query: query };
}

// `secondsLeft` is what remains of a 429 backoff.
function errorText(status, body, secondsLeft) {
    const e = body && body.error;
    if (status === 0) return qsTrId("spotify.apiTransport.cantReachSpotify");
    if (e && e.reason === "PREMIUM_REQUIRED") return qsTrId("spotify.apiTransport.playingFromIslaNeedsSpotify"); // i18n: not text
    if (e && e.reason === "NO_ACTIVE_DEVICE") return qsTrId("spotify.apiTransport.noDeviceOnlineToPlay"); // i18n: not text
    if (status === 429)
        return qsTrId("spotify.apiTransport.spotifyAskedToSlowDown").arg(Math.max(1, Math.ceil(secondsLeft)));
    if (e && e.message) return "Spotify: " + e.message; // i18n: not text
    return qsTrId("spotify.apiTransport.spotifyAnswered").arg(status);
}

// The Icons name that goes with errorText() in a notice.
function errorGlyph(status, body) {
    const reason = body && body.error ? body.error.reason : "";
    return status === 0
        ? "wifiOff"
        : reason === "PREMIUM_REQUIRED" // i18n: not text
          ? "crown" // i18n: not text
          : reason === "NO_ACTIVE_DEVICE" // i18n: not text
            ? "speakerOff"
            : status === 429
              ? "timerSand"
              : "alert"; // i18n: not text
}

// One authorized call; done(status, body, retryAfter) with retryAfter set on a 429.
function xhrSend(base, request, token, done) {
    const { method, path, query, body } = request;
    const params = Object.keys(query)
        .map((k) => encodeURIComponent(k) + "=" + encodeURIComponent(query[k]))
        .join("&");
    const xhr = new XMLHttpRequest();
    xhr.onreadystatechange = function () {
        if (xhr.readyState !== XMLHttpRequest.DONE) return;
        let parsed = null;
        if (xhr.responseText) {
            try {
                parsed = JSON.parse(xhr.responseText);
            } catch (e) {
                parsed = null;
            }
        }
        done(xhr.status, parsed, xhr.status === 429 ? xhr.getResponseHeader("Retry-After") : ""); // i18n: not text
    };
    xhr.open(method, base + path + (params ? "?" + params : ""));
    xhr.setRequestHeader("Authorization", "Bearer " + token); // i18n: not text
    if (body) {
        xhr.setRequestHeader("Content-Type", "application/json"); // i18n: not text
        xhr.send(JSON.stringify(body));
    } else {
        xhr.send();
    }
}
