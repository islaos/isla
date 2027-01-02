# Plugin system, API v1: design

## Loading QML from outside the shell (spike, Quickshell 0.3.1)

A file loaded by `file://` URL with `Qt.createComponent`, outside the config
root, can `import qs.<module>`, gets the same singletons, can use the module's
types as base types, and can import its siblings by relative path. One catch:
only modules the shell's own import graph reaches exist, so the host imports
`qs.plugin`. Compile errors are readable (`errorString()`); errors thrown in
handlers at run time are only warnings. So no second process, generated
config or copy into the config root is needed.

## Parts

| part | where | what it does |
|---|---|---|
| facade | `shell/plugin/` | the module `qs.plugin`, the whole public API |
| host | `shell/services/plugins/` | scan, load, unload, publish, failures |
| registry | `shell/services/plugins/registry/` | a leaf the glance list and the launcher read |
| CLI | `packages/isla-plugin/` | manifest rules, install, state, helper guard |
| page | `shell/apps/settings/pages/plugins/` | Settings > Plugins |

## Decisions

- **One validator, one writer.** `isla-plugin` (Python) validates manifests and
  is the only writer of `$XDG_STATE_HOME/isla/plugins.json` (enabled ids and
  settings values). The shell watches the file and asks `list --json`. It is a
  sibling of the shell's state rather than part of it, so the CLI works with no
  shell running and two writers never race.
- **Installed is not enabled.** `install` copies, validates and leaves it off.
  It runs no code of the plugin: git clones with hooks and submodules off,
  links that leave the folder and special files are refused.
- **All or nothing.** A plugin whose files do not all build contributes
  nothing.
- **The helper runs behind a guard**, a small process between it and the shell,
  so a flood is cut before it reaches the GUI thread.
- **A control is data, drawn by Isla.** A plugin gives the options, the one in
  place and a hint; the page draws them as its own, so a plugin cannot break the
  page's layout, keyboard or contrast.
- **A view is an app view.** `PluginViews` holds the one open, and joins
  `IslaState.closeApps` like Settings does. A raised view takes no keyboard,
  so a plugin cannot catch what you are typing.
- **A plugin's page is a `WebApp`.** It gets the same profile, link policy,
  pickers and zoom as Slack or Discord, minus notifications and restyling.
- **Nothing enabled, nothing running.** The shell watches `plugins.json` (and
  creates it once if missing); no process, timer or plugin object exists, and
  the registry lists are empty. The list is scanned when a plugin is enabled or
  the page is open.

## Lifecycle

installed (off) -> enabled -> loaded, or failed with a reason -> disabled ->
removed. A change to a loaded plugin's folder, version or component files
reloads it; a settings change only reassigns `plugin.settings`. Qt keeps
compiled components, so new content in a file already loaded is expected to
need a shell restart (not tested).

## Trust

A plugin is code you choose to run. Its QML lives in the shell's process with
your rights: it can read your files, start processes, reach the network, and
import any QML module, including Isla's internals if it ignores `check`. Its
helper is an ordinary program. Enabling is by id, so it also covers whatever is
later found under that id: an updated Nix plugin, or a folder you replace by
hand (`install` switches the id off first). `permissions` are declarations shown to you, not
enforced. `check` lints imports to keep plugins on the public API; it protects
compatibility, not you.

Fault isolation covers mistakes, not malice: bad manifests, wrong
`apiVersion`, missing files, QML compile errors, exceptions from `search`,
`activate` and `run`, and helpers that crash, flood or hang before `ready`.
It does not cover a synchronous infinite loop or unbounded memory use in plugin
QML, which stall or end the shell and cannot be stopped from inside it.
Recover with `isla-plugin disable <id>` and a shell restart.

## Versioning

`apiVersion` is one integer. Within 1, Isla only adds: new optional manifest
keys, facade types, properties and functions, and protocol events. Removing or
changing any of them means `apiVersion` 2; a plugin asking for a version Isla
does not speak is not loaded and says why. The manifest refuses unknown keys,
so a plugin using a newer key fails visibly on an older Isla. Everything in
`qs.*` other than `qs.plugin` is internal and changes freely.

## Gaps in v1

- `contributes.controls` is one kind of control (a choice) on one page (Power);
  no switches, sliders, or tiles on the Control center's front.
- No button, toggle or text field in the facade; cards use `PluginHead`,
  `PluginLabel` and plain QtQuick.
- On the Plugins page only the enable switches are reachable from the keyboard.
- Helper replies in parts are not exposed.

### Could Paseo be a plugin? (issue #2)

Checked on paper against the integration removed in `9abdd17`. Its state,
helper process, glance with `liveRank` and `attention`, launcher results,
settings and commands fit. Missing, each an API addition:

- temporary glances (a view can raise itself);
- peeks and notification center entries;
- a live strip in the hub;
- keyboard input and focus inside a card;
- focusing windows and launching apps;
- an app's own icon and group among the launcher's apps;
- a way for the sandbox to fake a plugin's backend (a helper setting or
  environment variable would do).
