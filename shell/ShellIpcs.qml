// The IPC targets of the small features (power, display, system, theme, wallpaper, notifications, settings, tools, annotate, camera, capture, viewer, ytmusic, wallhaven, workshop, recorder, notes, guide, polkit) the recording's corner marks and the floating camera, grouped for shell.qml, and the language's start.
import QtQuick
import Quickshell
import qs.appearance
import qs.apps.settings
import qs.apps.viewer
import qs.apps.ytmusic
import qs.camera
import qs.capture
import qs.glances.notes
import qs.glances.system
import qs.services.guide
import qs.services.i18n
import qs.services.plugins
import qs.notifications
import qs.polkit
import qs.services.annotate
import qs.services.camera
import qs.services.capture
import qs.services.display
import qs.services.power
import qs.services.profiles
import qs.services.recorder
import qs.services.tools
import qs.wallhaven
import qs.wallpaper
import qs.workshop

Scope {
    // The shell's language (services/i18n). shell.qml creates this object last
    // and QML evaluates the newest bindings first, so the texts are in before
    // anything asks for one.
    readonly property string language: I18n.code

    // The automatic profile per game runs without the Settings app.
    Component.onCompleted: GameProfiles.start()

    // The power mode's own IPC target, `isla-power`.
    PowerIpc {}

    // `isla-night` and `isla-display`.
    DisplayIpc {}

    // `isla-system`: Super+M's System card.
    SystemIpc {}

    // Light and dark, the palette and the Settings app's Appearance.
    ThemeIpc {}

    // The Wallpaper page and the wallpaper of each output.
    WallpaperIpc {}

    // `isla-notifications`: Super+Shift+N clears the ones on screen.
    NotificationsIpc {}

    // `isla-settings`: the Settings app (Super+Shift+comma).
    SettingsIpc {}

    // `isla-picker` and `isla-ocr`: the color picker and text from a region.
    ToolsIpc {}

    // `isla-annotate`: Super+Shift+D, the screenshot's Edit.
    AnnotateIpc {}

    // `isla-capture`: Print's bar and the direct shots.
    CaptureIpc {}

    // `isla-camera`: the floating camera (Super+Alt+C).
    CameraIpc {}

    // `isla-viewer`: Isla Viewer, for isla-open viewer and the pictures'
    // and videos' desktop entry.
    ViewerIpc {}

    // `isla-ytmusic`: YouTube Music (Super+Y).
    YouTubeMusicIpc {}

    // The Wallhaven page, with words to search.
    WallhavenIpc {}

    // The Steam Workshop page, with words to search.
    WorkshopIpc {}

    // `isla-recorder`: the screen recorder.
    RecorderIpc {}

    // `isla-notes`: the Scratchpad card.
    NotesIpc {}

    // The corners around a region being recorded.
    RecordMarks {}

    // The floating camera, a window of its own while it is open.
    FloatingCameraLoader {}

    // The Features map's IPC target.
    GuideIpc {}

    // `isla-plugins`: plugin commands and state.
    PluginIpc {}

    // The polkit dialog's IPC target.
    PolkitIpc {}
}
