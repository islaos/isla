// Spotify's playback clock: the one service file that imports Isla.Playback, created by URL (PlaybackState), so a missing module costs the interpolation and the lyrics alone.
import Isla.Playback
import qs.apps.spotify.service
import qs.apps.spotify.service.playback

// PlaybackState's position inputs; it steps while a view polls, playing,
// online, with a track: paused, offline or hidden, it does not step.
PlaybackClock {
    required property PlaybackState playback

    baseMs: playback.progressBase
    stampMs: playback.progressStamp
    playing: playback.isPlaying
    hasTrack: playback.track !== null
    durationMs: playback.track ? playback.track.durationMs : 0
    running: playback.active && playback.isPlaying && playback.track !== null && playback.api.online
}
