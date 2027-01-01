# Plugins

Write, install, configure and remove Isla plugins. The decisions and the trust
model are in [design.md](design.md), the helper's messages in
[protocol.md](protocol.md), the manifest in [plugin.schema.json](plugin.schema.json).

**A plugin runs inside the shell, with your rights.** Enable only what you would
run as a program. Its `permissions` are what the author declares, not a sandbox.

## Your first plugin, in ten minutes

```sh
isla-plugin new my-plugin        # my-plugin/plugin.json and Glance.qml
isla-plugin check my-plugin      # manifest, files and imports
isla-plugin install ./my-plugin  # copied in, still off
isla-plugin enable my-plugin     # now it runs
```

The new glance is in the Home widget gallery; to have it in the island's carousel
too, add it to the pill in edit mode. Edit your source folder,
then `isla-plugin remove my-plugin`, install and enable again. The shell keeps
compiled QML, so restart it after changing a file it has already loaded.

```qml
import QtQuick
import qs.plugin

PluginGlance {
    label: "My plugin"
    glyph: "*"

    row: Component {
        PluginRow {
            implicitWidth: text.implicitWidth + 28

            PluginLabel {
                id: text

                anchors.centerIn: parent
                text: "Hello"
            }
        }
    }
}
```

[examples/plugins/hello](../../examples/plugins/hello) uses everything below but controls.

## The manifest

A plugin is a folder named after its id, with a `plugin.json`:

| key | meaning |
|---|---|
| `id` | kebab-case or reverse-domain, at most 64 characters |
| `name`, `version` | one short line; `1.2.3` |
| `apiVersion` | `1` |
| `description`, `author`, `license` | one line each, optional |
| `permissions` | short lines shown before and after enabling |
| `helper` | optional command as a list, run in the plugin's folder |
| `contributes` | `glances`, `launcher`, `ipc`, `controls` (each `{id, file}`) and `settings` |

Each `file` is a PascalCase `.qml` file inside the folder. Each component `id`
is kebab-case, and is known outside as `<plugin>/<id>` (glances, controls) or
`<plugin>:<id>` (commands).

## The API: `import qs.plugin`

It is the only Isla module a plugin may import; `check` refuses other `qs.*`
imports and imports that leave the folder.

Every contribution has a `plugin` property: `pluginId`, `settings` (values by
key, reassigned on a change), `tr(key, count)`, `helper`, `helperFailure` and
`log(text)`. It is
set after the object is created, so guard bindings with `plugin?.`.

| type | root of | what to set |
|---|---|---|
| `PluginGlance` | a glance | `label`, `glyph`, `row`, `mini`, `card`, `expanded`, `actions(entry)`, and the other `GlanceDef` fields (`available`, `liveRank`, `attention`, `busyGuard`, `activate`, `hubText`) |
| `PluginSource` | a launcher source | `search(query)` returns up to five `{title, sub, glyph, score}`; `activate(result)` |
| `PluginCommand` | an IPC command | `run(argument)` returns a string |
| `PluginControl` | a control on a page | `title`, `options`, `current`, `hint`, `available`; `pick(value)` |

UI parts: `PluginRow` (the pill, 32 tall, set `implicitWidth`), `PluginCard`
(children stack as sections), `PluginHead` (`glyph`, `title`, `sub`, `onFold`),
`PluginLabel` (`bold`, `size`, `color`). `PluginTheme` has `ink`, `inkDim`,
`inkFaint`, `accent`, `danger`, `fill`, `raised`, `font` and `fontSize(px)`.

### A module in the expanded pill

`expanded` is optional: a `Component` whose root is an `Item` 32 tall. The
pill takes its width from `implicitWidth` (set that, not `width`, and elide
long text) and draws the dot separator itself. A glance with one is a chip in
Settings, Island, "Expanded pill shows", under its `label` and `glyph`, saved
as `<plugin>/<glance>`. The pill leaves it out while the plugin is off or
missing or `available` is false, and the saved choice stays. It is built on
every monitor whether or not the expanded pill is open, so keep it cheap.

```qml
expanded: Component {
    Item {
        implicitWidth: reading.implicitWidth
        implicitHeight: 32

        PluginLabel {
            id: reading

            anchors.verticalCenter: parent.verticalCenter
            text: "21 °C"
        }
    }
}
```

`plugin.helper.request(cmd, args, callback)` talks to the helper,
`callback(ok, result or error code, message)`; its events arrive in the
`message(event)` signal.

`search` runs on every keystroke and must not block. Ask the helper, keep the
answer in a property that `search` reads, and return it.

## Home widgets

Every glance can be a widget on Home (the pencil, then Add widget). With nothing
declared it has an S (1x1) and a Wide (2x1) form made from `mini` and
`hubText()`. To draw your own, set on the `PluginGlance`:

| field | meaning |
|---|---|
| `sizes` | the sizes `widget` draws: any of `"S"`, `"Wide"`, `"Large"` (4x2); read only when `widget` is set |
| `wideColumns` | columns Wide spans: `2` (default) or `4` |
| `widget` | a `Component` filling the widget's card |

```qml
sizes: ["S", "Wide"]
widget: Component {
    Item {
        property string size

        PluginLabel {
            anchors.centerIn: parent
            text: parent.size === "S" ? "Hi" : "Hello"
        }
    }
}
```

The card is 91x64 (S), 190x64 (Wide, 388x64 with `wideColumns: 4`) or 388x136
(Large), and Isla draws its background. The root item gets whichever of these
properties it declares: `size` (string), `live` (the panel is on screen: run
timers only then), `screenName` and `entry`. A control with its own `MouseArea`
takes its clicks; a click anywhere else opens the plugin's `card`. In edit mode
the content takes no input. Home keeps the widget's place while the plugin is
off.

## Controls on the Power page

A control puts a choice on the Power page, under Power mode, in the Control
center and in Settings. The plugin gives the data, Isla draws it.

```qml
PluginControl {
    id: control

    title: "Fan"
    options: [{ value: "quiet", label: "Quiet", glyph: "-" }, { value: "full", label: "Full", glyph: "+" }]
    current: "quiet"
    hint: current === "quiet" ? "Slow and silent" : "Fast and loud"

    function pick(value) {
        current = value;
    }
}
```

Two to four options, `value` and `label` required. A `current` that is no
option's value selects none. While `available` is false the options fade out
and take no input. An older Isla refuses a manifest with `controls`.

## Settings

Declare them; Isla draws them on Settings > Plugins.

```json
{ "key": "loud", "type": "boolean", "label": "Loud", "default": false }
```

Types: `boolean`, `string`, `number` (`min`, `max`, `step`) and `choice`
(`choices: [{value, label}]`). `description` is optional. From a shell:
`isla-plugin set <id> <key> <value>`.

## Languages

A plugin's text lives in files, one per language, and follows the language picked
in Settings while it runs. `i18n/en.json` is the source, `i18n/pt-BR.json` a
translation (a folder `i18n/pt-BR/` of several files works too):

```json
{
  "title": "Lamps",
  "@title": "The card's head: a note for translators",
  "at": "At %1%",
  "lit": { "one": "%n lamp on", "other": "%n lamps on" },
  "manifest.name": "Lamps",
  "manifest.settings.loud.label": "Loud"
}
```

```qml
title: plugin?.tr("title") ?? ""
sub: plugin?.tr("lit", count) ?? ""
```

- Call `tr` in a binding, never store what it returns: the binding follows a
  change of language.
- `manifest.*` keys translate what `plugin.json` says: `name`, `description`,
  `permissions.<index>`, `settings.<key>.label`, `.description` and
  `.choices.<value>`. Without one, the manifest's own text shows.
- A language or a key a plugin lacks shows in English. Plurals use `one` and
  `other`.
- `isla-plugin check` fails when a language misses a key or has one too many,
  when `%1` or a plural differs, and when the code asks for a key no file has.
  Run it in your plugin's CI.

## Commands

```sh
qs -c isla ipc call isla-plugins run hello:greet Ada
qs -c isla ipc call isla-plugins status     # loaded plugins and why one failed
isla-plugin list [--json]
isla-plugin install <folder | git URL>
isla-plugin enable <id>
isla-plugin disable <id>
isla-plugin remove <id>
isla-plugin rescan                 # tell a running shell to list them again
```

Git URLs start with `https://`, `ssh://`, `git@` or `file://`; the plugin is at
the repository's root.

## With Home Manager

```nix
modules.isla.plugins.hello = ./plugins/hello;
```

The folder is linked read only into `$XDG_DATA_HOME/isla/plugins`. It still has
to be enabled. A folder with the same id in `$XDG_CONFIG_HOME/isla/plugins`
wins, and the list says so.

## When it fails

The Plugins page and `isla-plugin list` or `isla-plugins status` give the
reason: a bad manifest or a missing file stops the plugin from loading; a QML
error loads nothing of it; a helper that keeps exiting, floods, or never says
`ready` is stopped. Disable and enable to try again. Warnings go to the
shell's log.
