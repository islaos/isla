// Dev IPC for the weather glance: a fake forecast and night light's place (isladevweather).
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services.system

Scope {
    id: dev

    IpcHandler {
        target: "isladevweather"

        function fake(): string {
            const w = Weather;
            w.fake = true;
            w.place = "Lisbon";
            w.temperature = 20;
            w.code = 3;
            w.day = true;
            w.hours = [[14, 3, 20], [15, 3, 21], [16, 2, 21], [17, 61, 18], [18, 65, 17], [19, 61, 16]].map(h => ({
                        hour: h[0],
                        code: h[1],
                        day: true,
                        temp: h[2],
                        chance: h[0] >= 17 ? 80 : 20
                    }));
            w.rainHour = 17;
            w.rainChance = 80;
            w.min = 14;
            w.max = 22;
            w.updatedAt = Date.now() - 12 * 60000;
            w.ready = true;
            return "ok";
        }
        // Night light's place: "lat lon name", or "" for none (not
        // known yet). Sets the coordinates only; the forecast is untouched.
        function place(spec: string): string {
            const p = spec.trim().split(/\s+/);
            Weather.latitude = p.length >= 2 ? Number(p[0]) : NaN;
            Weather.longitude = p.length >= 2 ? Number(p[1]) : NaN;
            Weather.place = p.slice(2).join(" ");
            return "ok";
        }
        function clear(): string {
            Weather.ready = false;
            Weather.fake = false;
            Weather.hours = [];
            Weather.rainHour = -1;
            return "ok";
        }
    }
}
