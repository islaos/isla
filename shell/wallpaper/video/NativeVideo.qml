// Isla.Wallpaper's video wallpaper with its poster: one of the two files importing Isla.Wallpaper's video types, compiled by URL in VideoKit so a missing module costs the videos alone.
import QtQuick
import Isla.Wallpaper
import qs.services.wallpaper

// VideoWallpaper runs the sandboxed player; this adds the poster. Its
// first frame on screen is grabbed (PosterWriter, at the item's pixel
// size) while `hold` keeps the player prerolled on that frame, so the
// poster is the picture the video starts on; an existing poster answers
// at once. `posterSaved` hands the path to the layer. A video the player
// or Isla's checks refuse goes into Videos.broken, which makes the layer
// show the still instead.
VideoWallpaper {
    id: video

    // The poster's key when the grab was asked, "" when none is pending.
    property string grabbing: ""

    signal posterSaved(string key, string path)

    hold: grabbing !== ""

    onFirstFrame: {
        if (posterKey === "")
            return;
        grabbing = posterKey;
        writer.save(video, posterKey, pixelSize);
    }
    onStatusChanged: if (status === "error")
        Videos.markBroken(source, error, limit)
    onSourceChanged: grabbing = ""

    PosterWriter {
        id: writer

        onSaved: (key, path) => {
            if (key !== video.grabbing)
                return;
            video.grabbing = "";
            video.posterSaved(key, path);
        }
        onFailed: key => {
            if (key !== video.grabbing)
                return;
            console.warn("isla: no poster for " + video.source); // i18n: not text
            video.grabbing = "";
        }
    }
}
