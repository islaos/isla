// Dev IPC for the agents (isladevpaseo): the fake isla-paseo's clock and scenes, the agents' state, opening the overview or a prompt.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.glances.agents.live
import qs.services.island
import qs.services.paseo

// Needs the fake helper (ISLA_PASEO_FAKE=1, PROTOCOL.md "Fake mode"):
//   at(t)                    runs the fake timeline to t seconds (earlier
//                            restarts it first)
//   pause(on)                "1" holds the fake clock, "0" lets it run
//   offline(on)              "1" the daemon goes away, "0" it comes back
//   resolve(id, behavior)    answers a request as if in Paseo's window
//                            (allow, deny)
//   reset()                  back to 0 s
//   state()                  status, counts and pending prompt ids (JSON)
//   overview(screen)         opens the agents overview on that island
//   prompt(screen, id)       opens a prompt's card ("" for the first)
Scope {
    id: dev

    function call(cmd, args) {
        Paseo.devRequest(cmd, args, (ok, r) => {
            if (!ok)
                console.warn("isladevpaseo:", cmd, JSON.stringify(r));
        });
        return Paseo.fake ? "ok" : "not fake";
    }

    IpcHandler {
        target: "isladevpaseo"

        function at(t: real): string {
            return dev.call("fakeAt", {
                t: t
            });
        }

        function pause(on: string): string {
            return dev.call("fakePause", {
                on: on !== "0"
            });
        }

        function offline(on: string): string {
            return dev.call("fakeOffline", {
                on: on !== "0"
            });
        }

        function resolve(id: string, behavior: string): string {
            return dev.call("fakeResolve", {
                requestId: id,
                behavior: behavior || "allow"
            });
        }

        function reset(): string {
            return dev.call("fakeReset", {});
        }

        function state(): string {
            return JSON.stringify({
                status: Paseo.status,
                fake: Paseo.fake,
                counts: Agents.counts,
                agents: Paseo.agents.length,
                prompts: Paseo.prompts.map(p => p.id),
                queue: Agents.queue.length
            });
        }

        function overview(screen: string): string {
            const d = Decks.deck(screen);
            if (!d)
                return "no deck";
            d.open({
                key: "agents",
                id: "agents",
                kind: "glance",
                data: null
            });
            return "ok";
        }

        function prompt(screen: string, id: string): string {
            const d = Decks.deck(screen);
            const p = id !== "" ? Paseo.prompt(id) : Paseo.prompts[0];
            if (!d || !p)
                return "no deck or prompt";
            Agents.openPrompt(d, p);
            return "ok";
        }
    }
}
