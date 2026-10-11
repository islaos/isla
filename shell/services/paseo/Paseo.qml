pragma Singleton

// The Paseo agents service: runs isla-paseo, keeps the daemon's agents and their prompts, answers prompts, opens agents in Paseo.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.services.core
import qs.services.system

// The only door to the Paseo daemon: the helper
// (packages/isla-paseo/PROTOCOL.md) speaks to it, this keeps what it
// reports. `agents` holds its agent objects (id, title, providerLabel,
// state, project, workspace, parentId, startedAt, verb, prompts, ...);
// `prompts` every pending prompt, oldest agent first. The signals carry
// the moments the island announces: a new prompt, one resolved (by the
// island or in Paseo), a turn finished or failed.
Singleton {
    id: root

    property string status: "offline"
    property string serverId: ""
    property bool fake: false
    property var agents: []
    readonly property bool online: status === "online"
    readonly property var prompts: agents.filter(a => a.state === "waiting").reduce((all, a) => all.concat(a.prompts), [])
    // Paseo's own window has the keyboard: what it shows needs no peek.
    readonly property bool focused: {
        const t = Hyprland.activeToplevel;
        return t !== null && Windows.classOf(t) === "paseo-desktop";
    }
    // The desktop app, which takes `paseo://` links as an argument.
    readonly property string desktop: Quickshell.env("ISLA_PASEO_DESKTOP") || "paseo-desktop"

    signal prompted(var prompt, bool fresh)
    signal resolved(string agentId, string requestId, string outcome, string by)
    signal finished(var agent, var durationMs)
    signal failed(var agent, string error)

    function agent(id) {
        return agents.find(a => a.id === id) ?? null;
    }

    function prompt(requestId) {
        return prompts.find(p => p.id === requestId) ?? null;
    }

    // Answers `p` with { actionId } | { answers } | { dismiss: true };
    // cb(ok, error). The outcome arrives as `resolved`.
    function respond(p, args, cb) {
        helper.request("respond", Object.assign({
            agentId: p.agentId,
            requestId: p.id
        }, args), (ok, error) => cb && cb(ok, error));
    }

    // The agent in Paseo's window: its deep link through the desktop
    // app (a running one routes it and comes forward).
    function open(agentId) {
        Windows.focusApp(["paseo-desktop"]);
        if (serverId !== "")
            Quickshell.execDetached([desktop, "paseo://h/" + serverId + "/agent/" + agentId]);
    }

    function openApp() {
        if (!Windows.focusApp(["paseo-desktop"]))
            Quickshell.execDetached([desktop]);
    }

    // Dev only (fake helper): a raw request, cb(ok, result or error).
    function devRequest(cmd, args, cb) {
        if (!fake)
            return cb && cb(false, "notFake");
        helper.request(cmd, args || {}, (ok, r) => cb && cb(ok, r));
    }

    function devRestart() {
        agents = [];
        helper.restartNow();
    }

    function upsert(a) {
        const i = agents.findIndex(x => x.id === a.id);
        agents = i < 0 ? agents.concat([a]) : agents.map(x => x.id === a.id ? a : x);
    }

    function handle(m) {
        switch (m.event) {
        case "status":
            status = m.state;
            serverId = m.serverId || serverId;
            break;
        case "agents":
            agents = m.agents;
            break;
        case "agent":
            upsert(m.agent);
            break;
        case "removed":
            agents = agents.filter(a => a.id !== m.id);
            break;
        case "prompt":
            prompted(m.prompt, m.fresh);
            break;
        case "resolved":
            resolved(m.agentId, m.requestId, m.outcome, m.by);
            break;
        case "finished":
            finished(agent(m.agentId), m.durationMs);
            break;
        case "failed":
            failed(agent(m.agentId), m.error);
            break;
        }
    }

    CoreProcess {
        id: helper

        binary: Quickshell.env("ISLA_PASEO_BIN") || "isla-paseo"
        name: "isla-paseo"
        wanted: true
        onEvent: m => {
            if (m.event !== "ready")
                return root.handle(m);
            root.fake = !!m.fake;
            helper.markReady();
        }
        onStopped: {
            root.agents = [];
            root.status = "offline";
        }
    }
}
