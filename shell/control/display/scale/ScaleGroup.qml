pragma ComponentBehavior: Bound

// The Displays section's monitors group: per monitor its resolution, scale (100%, 125%, 150%) and refresh rate, then "Changes apply for this session" with Keep and the seconds left before they go back.
import QtQuick
import qs.control.display
import qs.control.display.monitor
import qs.control.parts
import qs.services.display
import qs.services.monitors
import qs.services.state
import qs.settings

// HANDOFF "Slice 15", Displays, runtime only (decision 8): each choice
// goes to Hyprland at once through MonitorConfig and comes back after
// 15 s unless Keep is pressed; a Hyprland reload brings Nix's rules back
// anyway. Only scales the mode divides into whole pixels are offered,
// which Hyprland takes as asked. The countdown is the number in a 2 ch
// tabular box. Under each monitor's row: its Resolution (a pick list when
// it reports more than one; the safe mode hint when its EDID was lost),
// its Scale, its Refresh rate when it has more than one. One pick list
// is open at a time (`openName`). Keyboard stops (`stops`): each
// monitor's resolution row and, while open, its resolutions, its scale,
// its refresh rate, then Keep while a change waits; Left and Right move
// a scale or a rate.
Group {
    id: group

    property int focusIndex: -1
    property string openName: ""

    // A keyboard pick closed a list: the keys go back to its row (the
    // group's stop `i`) rather than land on whatever now sits at their
    // index (the next monitor's).
    signal refocus(int i)

    readonly property var monitors: Screens.list.filter(s => MonitorConfig.find(s.name) !== null)
    readonly property var stopList: monitors.reduce((all, s) => all.concat(resStops(s), [{ kind: "scale", name: s.name }], MonitorConfig.rates(s.name).length > 1 ? [{ kind: "rate", name: s.name }] : []), []).concat(MonitorConfig.pending ? [{ kind: "keep" }] : [])
    readonly property int stops: stopList.length

    // The resolution row's stops: the row, then each resolution while open.
    function resStops(s) {
        if (!picks(s))
            return [];
        const count = s.name === openName ? MonitorConfig.resolutions(s.name).length : 0;
        return Array.from({ length: 1 + count }, (_, at) => ({ kind: "res", name: s.name, at: at }));
    }

    // A pick list only when there is something to pick.
    function picks(s) {
        return s.lost === "" && MonitorConfig.resolutions(s.name).length > 1;
    }

    function focusOf(kind, name) {
        const s = stopList[focusIndex];
        return !!s && s.kind === kind && (kind === "keep" || s.name === name);
    }

    function resFocus(name) {
        return focusOf("res", name) ? stopList[focusIndex].at : -1;
    }

    function activate(i) {
        const s = stopList[i];
        if (s?.kind === "keep")
            MonitorConfig.keep();
        else if (s?.kind === "res" && s.at === 0)
            openName = openName === s.name ? "" : s.name;
        else if (s?.kind === "res") {
            const key = MonitorConfig.resolutions(s.name)[s.at - 1]?.key;
            openName = "";
            refocus(i - s.at);
            if (key && key !== current(s.name))
                MonitorConfig.setResolution(s.name, key);
        }
    }

    function current(name) {
        const m = MonitorConfig.find(name);
        return m ? m.width + "x" + m.height : "";
    }

    // The choice one step left or right, as a click would pick it.
    function adjust(i, dir) {
        const s = stopList[i];
        if (!s || s.kind === "keep" || s.kind === "res")
            return false;
        const options = s.kind === "scale" ? scaleOptions(s.name) : rateOptions(s.name);
        const m = MonitorConfig.find(s.name);
        const at = options.findIndex(o => o[0] === (s.kind === "scale" ? nearest(options, m.scale) : Math.round(m.refreshRate)));
        const next = options[Math.max(0, Math.min(options.length - 1, at + dir))];
        if (next && next[0] !== options[at]?.[0])
            pick(s.kind, s.name, next[0]);
        return true;
    }

    // The scales this monitor's mode takes nearest to 100, 125 and 150%
    // (2560x1440 has no 150%: 160%).
    function scaleOptions(name) {
        return MonitorConfig.scales(name);
    }

    function rateOptions(name) {
        return MonitorConfig.rates(name).map(r => [Math.round(r), Math.round(r) + " Hz", r]);
    }

    function nearest(options, value) {
        return options.reduce((best, o) => Math.abs(o[0] - value) < Math.abs(best - value) ? o[0] : best, options[0][0]);
    }

    function pick(kind, name, value) {
        if (kind === "scale")
            MonitorConfig.apply(name, { scale: value });
        else
            MonitorConfig.apply(name, { refreshRate: rateOptions(name).find(o => o[0] === value)[2] });
    }

    Repeater {
        model: group.monitors

        delegate: Column {
            id: monitor

            required property var modelData
            readonly property var config: MonitorConfig.find(modelData.name)

            width: parent.width

            InfoRow {
                glyph: Theme.glyph.monitor
                title: monitor.modelData.label
                sub: monitor.modelData.sub
            }

            ModeHint {
                visible: monitor.modelData.lost !== ""
                mode: monitor.modelData.lost
            }

            ResolutionRow {
                visible: group.picks(monitor.modelData)
                name: monitor.modelData.name
                label: monitor.modelData.label
                open: group.openName === monitor.modelData.name
                focusIndex: group.resFocus(monitor.modelData.name)
                onToggled: group.openName = group.openName === monitor.modelData.name ? "" : monitor.modelData.name
                onPicked: group.openName = ""
            }

            InfoRow {
                visible: monitor.modelData.lost === "" && !group.picks(monitor.modelData)
                indent: true
                title: "Resolution"
                sub: group.current(monitor.modelData.name) + ", the only one it reports"
            }

            InfoRow {
                indent: true
                title: "Scale"

                Segmented {
                    label: monitor.modelData.label + " scale"
                    options: group.scaleOptions(monitor.modelData.name)
                    current: monitor.config ? group.nearest(options, monitor.config.scale) : 1
                    focused: group.focusOf("scale", monitor.modelData.name)
                    onPicked: value => group.pick("scale", monitor.modelData.name, value)
                }
            }

            InfoRow {
                visible: rates.options.length > 1
                indent: true
                title: "Refresh rate"

                Segmented {
                    id: rates

                    label: monitor.modelData.label + " refresh rate"
                    options: group.rateOptions(monitor.modelData.name)
                    current: monitor.config ? Math.round(monitor.config.refreshRate) : 0
                    focused: group.focusOf("rate", monitor.modelData.name)
                    onPicked: value => group.pick("rate", monitor.modelData.name, value)
                }
            }
        }
    }

    KeepRow {
        focused: group.focusOf("keep", "")
    }
}
