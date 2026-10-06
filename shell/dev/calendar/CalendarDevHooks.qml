// Dev only (ISLA_DEV=1): the calendar's test hooks (clock, store, scenes), one IpcHandler file each.
import Quickshell

// DevHooks.qml loads this with the other areas; each calendar dev file adds
// one line below.
Scope {
    ClockDev {}
    SceneDev {}
    CalendarDumpDev {}
}
