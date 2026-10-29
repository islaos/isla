// Dev only (ISLA_DEV=1): the island's test hooks, one IpcHandler per area, for the sandbox and its scene scripts.
import Quickshell
import qs.dev.annotate
import qs.dev.bluetooth
import qs.dev.calendar
import qs.dev.display
import qs.dev.guide
import qs.dev.input
import qs.dev.mail
import qs.dev.paseo
import qs.dev.perf
import qs.dev.power
import qs.dev.tools
import qs.dev.viewer
import qs.dev.wallpaper

// shell.qml loads this only with ISLA_DEV=1. Each area adds its own
// IpcHandler file here (target "isladev" for the deck, "isladev<Area>"
// for the fakes an area's scenes need) and one line below.
Scope {
    DeckDev {}
    StateDev {}
    NotifyDev {}
    TraceDev {}
    GlancesDev {}
    PanelDev {}
    InputDev {}
    LiveDev {}
    BubbleDev {}
    CalendarDevHooks {}
    PaseoDev {}
    FramesDev {}
    InUseDev {}
    StallDev {}
    BluetoothDev {}
    PowerDev {}
    ToolsDev {}
    AnnotateDev {}
    HiddenInputDev {}
    WallpaperDev {}
    WorkshopDev {}
    ModesDev {}
    GuideDev {}
    ViewerDev {}
    MailDev {}
}
