// Dev IPC for the device battery (isladevbattery): rewrites what the helper said about the fake mouse, headset and keyboard.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services.games
import qs.services.peripherals

// `kind` is "mouse", "headset" or "keyboard". The helper's next event overwrites these.
Scope {
    id: dev

    function change(kind: string, edit: var): string {
        let found = false;
        const list = Object.values(Peripherals.readings).map(r => {
            if (r.kind !== kind)
                return r;
            found = true;
            return edit(Object.assign({}, r));
        });
        Peripherals.take(list.filter(r => r !== null));
        return found ? "ok" : "no such device";
    }

    IpcHandler {
        target: "isladevbattery"

        function set(kind: string, percent: int, charging: bool): string {
            return dev.change(kind, r => Object.assign(r, {
                    battery: {
                        percent: percent,
                        charging: charging
                    }
                }));
        }
        function sleep(kind: string, asleep: bool): string {
            return dev.change(kind, r => Object.assign(r, {
                    online: !asleep
                }));
        }
        // How the keyboard is connected: "cable", "bluetooth" or "receiver"; a cable or receiver without a battery is stock firmware.
        function connect(how: string): string {
            return dev.change("keyboard", r => Object.assign(r, {
                    connection: how,
                    battery: null
                }));
        }
        function remove(kind: string): string {
            return dev.change(kind, () => null);
        }
        function game(running: bool): string {
            Games.running = running ? [
                {
                    name: "Fake game"
                }
            ] : [];
            return "ok";
        }
        function state(): string {
            return JSON.stringify({
                devices: Peripherals.devices.map(d => [d.kind, d.percent, d.charging, d.online]),
                warned: LowBattery.warned
            });
        }
    }
}
