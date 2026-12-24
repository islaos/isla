# Development

## Getting started

You need x86_64 Linux and Nix with flakes. Isla's patched QtWebEngine comes
from a binary cache ([Qt stack](qt.md)). Before the first build run:

```bash
nix build --dry-run .#isla-sandbox
```

If it lists `qtwebengine-*.drv` as to be built, stop: that is a Chromium
build. `nix develop` installs the pre-commit hook. Then read
[`AGENTS.md`](../AGENTS.md) (the rules), find files through
[`INDEX.md`](../INDEX.md) and see [architecture](architecture.md).

## The sandbox

All testing happens in `isla-sandbox`, a headless Hyprland of its own, never
on your live session ([details](sandbox.md)).

```bash
nix run .#isla-sandbox -- start ./shell     # prints ISLA_SANDBOX=/tmp/isla-XXXXXX
S="nix run .#isla-sandbox -- -s /tmp/isla-XXXXXX"
$S shot DP-2 full.png     # screenshot a monitor
$S move 1280 15           # hover the island
$S restart                # after QML edits
$S stop
```

In zsh, use an array instead: `S=(nix run .#isla-sandbox -- -s ...)`. Start
with `ISLA_DEV=1` to get the `isladev*` IPC targets that open views and set
preferences without the pointer.

## Tests

Pick the level that fits the change, and add a regression test for each fixed
bug.

- Unit: keep decisions in pure functions and test them. Rust crates use
  `cargo test` inside `packages/<crate>`; JavaScript helpers use `node --test`
  style scripts under `tools/`.
- Flake checks: `nix flake check --no-build` evaluates everything; build one
  with `nix build .#checks.x86_64-linux.<name>` (see `nix/checks.nix`).
- End to end: the sandbox, plus `nix run .#storybook-check` and
  `nix run .#ui-check` for looks and interaction flows
  ([`tools/ui`](../tools/ui/README.md)). Both are slow.

## Gates

```bash
nix run .#quality-fast                 # while working
nix run .#quality                      # before the pull request
nix run .#quality -- --write-index     # after adding or re-describing a file
nix fmt
```

New code keeps to 100 code lines per file and 30 per function. Every source
file starts with a one-line comment; it becomes its entry in the module's page.

## Adding a glance

A glance is a folder under `shell/glances/`. This example, `today`, shows the
date; `Clock` is the service it reads. Keep state and decisions in a service
under `shell/services/`, and only views in the glance.

### 1. The four files

`shell/glances/today/TodayGlance.qml`, what the glance is:

```qml
// The Today glance: the date in the pill, the weekday in a bubble, and a card with both.
import QtQuick
import qs.glances.kit

GlanceDef {
    name: "today"
    label: "Today"
    glyph: String.fromCodePoint(0xF00ED)
    row: Component {
        TodayRow {}
    }
    mini: Component {
        TodayMini {}
    }
    card: Component {
        TodayCard {}
    }
}
```

`shell/glances/today/TodayRow.qml`, its line in the pill:

```qml
// The Today row in the pill: the date.
import QtQuick
import qs.glances.kit
import qs.glances.parts
import qs.services.system

GlanceRow {
    implicitWidth: line.implicitWidth + 28

    Label {
        id: line

        anchors.centerIn: parent
        bold: true
        text: Clock.date
    }
}
```

`shell/glances/today/TodayMini.qml`, its bubble and hub tile:

```qml
// The Today bubble: the short date.
import QtQuick
import qs.glances.parts
import qs.services.system

Item {
    implicitWidth: line.implicitWidth
    implicitHeight: 32

    Label {
        id: line

        anchors.centerIn: parent
        bold: true
        text: Clock.shortDate
    }
}
```

`shell/glances/today/TodayCard.qml`, the card a click opens:

```qml
// The Today card: the date and the time.
import QtQuick
import qs.glances.parts
import qs.services.system

CardBody {
    id: card

    Section {
        shown: card.shown
        delay: 60

        CardHead {
            glyph: String.fromCodePoint(0xF00ED)
            title: Clock.date
            sub: Clock.time
            back: card.fromPanel
            onFold: card.closeRequested()
        }
    }
}
```

### 2. Register it

In `shell/glances/Glances.qml`, add `import qs.glances.today` and a
`TodayGlance {},` line in `builtin`.

### 3. Give it a place

In `shell/services/state/base/IslaStateSettings.qml`, add `"today"` to
`glanceNames`, where it should sit in the first-run order (or to
`glanceOptional` to keep it hidden until the user pins it). Temporary and
live glances skip this step.

### 4. Try it

```bash
ISLA_DEV=1 nix run .#isla-sandbox -- start ./shell
$S qs ipc call isladevpanel tile DP-2 today          # its card
$S qs ipc call isladevpanel open DP-2 panel          # its hub tile
$S qs ipc call isladevstate setPref glancePill '["today"]'
$S move 1280 15; $S scroll 1                         # its row in the pill
```

A QML error shows in `$ISLA_SANDBOX/quickshell.log`.

### 5. Finish it

Run the gates with `--write-index`, which adds a line for the `today` folder to
`shell/glances/README.md`; write its sentence there, and attach screenshots to
the pull request. To offer quick actions, override `actions(entry)`; to make it a live
activity at the front of the carousel, set `liveRank`
(`shell/glances/kit/GlanceDef.qml` documents every property).
