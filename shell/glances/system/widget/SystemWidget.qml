pragma ComponentBehavior: Bound

// The system widget: CPU (S), CPU, memory and GPU temperature (Wide), or meters, uptime and network (Large).
import QtQuick
import qs.glances.parts.widget
import qs.services.sampler
import qs.services.state
import "../format.js" as Format

SizedWidget {
    id: widget

    SamplerWatch {
        active: widget.live && widget.visible
        kinds: widget.size === "S" ? ["cpu"] : ["cpu", "memory", "gpu", "disks", "network", "load"] // i18n: not text
        interval: 2000
    }

    smallForm: Component {
        TileStat {
            glyph: Theme.glyph.cpu
            value: Format.percent(Sampler.cpu?.usage)
            title: "CPU" // i18n: not text
        }
    }

    wideForm: Component {
        SystemColumns {}
    }

    largeForm: Component {
        SystemMeters {}
    }
}
