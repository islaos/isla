// Dev IPC for the Power page (isladevpower): a test locker, and Keep awake, Game mode and the countdown as JSON.
import QtQuick
import Quickshell.Io
import qs.services.power
import qs.services.state
import qs.services.system

// For scene scripts against the system fakes (--with-system-fakes):
//   locker(cmd)  the command Lock runs, words split on spaces ("" puts
//                Noctalia's back); the sandbox points it at the fake
//                logind (`busctl --system call ... LockSessions`), so a
//                Lock shows in `isla-sandbox fake session`
//   awake(s)     Keep awake on for `s` seconds, to watch it end ("ok")
//   rewind(s)    the wall clock jumps `s` seconds ahead for Keep awake's
//                deadline only, its timer unaware, as after a resume
//                (nothing calls Clock.tick): only `resumed` or the next
//                minute turn can end it ("ok", "off" when it is off)
//   ask(screen)  the Restart countdown on that monitor, as the Power
//                page's button asks it; cancel() ends it (for the perf
//                tools' open:close pairs)
//   suspend()    Suspend, as the Power page's button asks it (lock first)
//   lock()       Lock, as the Power page's button asks it (a --slow-cpu
//                sandbox's lock then runs under the island's cap)
//   state()      {"mode", "held", "awake": {on, until, minutes}, "game":
//                {on, auto, clients, cookie, restore}, "session": {action,
//                screen, left, error}}
IpcHandler {
    target: "isladevpower"

    function locker(cmd: string): string {
        const words = cmd.trim().split(/\s+/).filter(w => w !== "");
        Session.lockCommand = words.length > 0 ? words : ["noctalia", "msg", "session", "lock"];
        return JSON.stringify(Session.lockCommand);
    }

    function awake(seconds: int): string {
        KeepAwake.enable();
        KeepAwake.until = Clock.ms() + seconds * 1000;
        KeepAwake.arm();
        return "ok";
    }

    function rewind(seconds: int): string {
        if (!KeepAwake.on || KeepAwake.until <= 0)
            return "off";
        KeepAwake.until -= seconds * 1000;
        return "ok";
    }

    function ask(screen: string): string {
        Session.ask("reboot", screen);
        return Session.action;
    }

    function cancel(): string {
        Session.cancel();
        return "ok";
    }

    function lock(): string {
        Session.lock();
        return "ok";
    }

    function suspend(): string {
        Session.suspend();
        return "ok";
    }

    function state(): string {
        return JSON.stringify({
            mode: Power.mode,
            held: Power.held,
            awake: {
                on: KeepAwake.on,
                until: KeepAwake.until,
                minutes: KeepAwake.minutes
            },
            game: {
                on: GameMode.on,
                auto: GameMode.auto,
                clients: GameMode.clients,
                cookie: GameMode.cookie,
                restore: IslaState.gameRestore
            },
            session: {
                action: Session.action,
                screen: Session.screen,
                left: Session.action !== "" ? Math.max(0, Session.deadline - Date.now()) : 0,
                error: Session.error
            }
        });
    }
}
