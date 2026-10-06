// Dev IPC for the island's time (isladevclock): moves Clock to a scene's moment so the calendar plays it.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services.system

// `qs ipc call isladevclock <fn> ...` (ISLA_DEV=1):
//   set(iso)      the island's time is `iso` now ("2026-10-06T09:32:00",
//                 local) and runs on from there
//   real()        back to the real time
//   now()         the island's time, ISO local
Scope {
    IpcHandler {
        target: "isladevclock"

        function set(iso: string): string {
            const at = new Date(iso);
            if (isNaN(at.getTime()))
                return "bad time: " + iso;
            Clock.offset = at.getTime() - Date.now();
            return "ok";
        }
        function real(): string {
            Clock.offset = 0;
            return "ok";
        }
        function now(): string {
            return Qt.locale("C").toString(new Date(Clock.ms()), "yyyy-MM-dd'T'HH:mm:ss");
        }
    }
}
