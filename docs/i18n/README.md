# Translating Isla

English is the source language and lives in the code. Every other language is
one catalog file, `packages/isla-native/i18n/catalogs/isla_<code>.ts`. A string
with no translation shows in English.

The language is picked in Settings (Super+Shift+comma), Island settings,
Language. `System`, the default, follows `LC_ALL`, `LC_MESSAGES` or `LANG`:
`pt_BR` tries `pt_BR`, then `pt`, then English. A change applies at once.

Translated so far, in Brazilian Portuguese: the Control center
(`shell/control/`), the Settings app (except the Games, Focus, Appearance and
Wallpaper pages), Island settings, the Plugins page, the plugin views' own
chrome, the Features registry and map, the launcher, the notifications and the
glances, the lock screen, the greeter, the panel, capture and annotate, the
dialogs, OSDs and pickers, with the rows of their menus and the pill's edit mode. Text a plugin
supplies stays the plugin's, and so does what an external tool prints (a
recorder's log, a Tailscale message).

## For translators

No QML needed. A `.ts` file opens in Qt Linguist, or in Weblate (format "Qt
Linguist translation file", file mask
`packages/isla-native/i18n/catalogs/isla_*.ts`).

### Add a language

1. Create `packages/isla-native/i18n/catalogs/isla_es.ts` (use `pt_PT` or
   similar for a regional variant), with that code in `language`:

   ```xml
   <?xml version="1.0" encoding="utf-8"?>
   <!DOCTYPE TS>
   <TS version="2.1" language="es_ES">
   </TS>
   ```

2. `nix run .#i18n-update` fills it with every string.
3. `git add` it (Nix only builds files git knows).

It then appears in the language list by itself.

### Edit

- Read the context (the file the text is in) and the comment, if there is one.
- Keep `%1`, `%2` and `%n` exactly; you may move them in the sentence.
- Plurals have one field per form of your language.
- Keep it short: the island is small and long text gets cut. Write what a
  desktop system in your language would say, not a word for word rendering.
- Brands, units and key names stay as they are.
- Leave a string empty if unsure. It shows in English.

`isla_en.ts` holds only the English plural forms.

### Test

```bash
isla=$(nix build --no-link --print-out-paths .#isla-native)
nix run .#isla-sandbox -- start ./shell --env LC_ALL= \
  --env LC_MESSAGES=pt_BR.UTF-8 --env QML_IMPORT_PATH=$isla/lib/qt-6/qml
```

Run the `export ISLA_SANDBOX=...` line it prints, then
`nix run .#isla-sandbox -- qs ipc call isla openControl network` and
`nix run .#isla-sandbox -- screenshot shot.png` (see `docs/sandbox.md`). After
an edit, `stop`, build and start again. Look for cut or overlapping text.

## For developers

### Mark text

```qml
text: qsTr("Turn on Bluetooth to use %1.").arg(name)
text: qsTr("%n device(s)", "", count)
//: Verb, on a button that keeps the new display scale.
label: qsTr("Keep")
```

- Whole sentences with `%1` placeholders. Never join translated pieces.
- Plurals use `%n`, never a ternary. Fill both forms in `isla_en.ts` too;
  without the module the source shows, "(s)" included.
- Add a `//:` comment above a short or ambiguous string.
- The context is the file's base name, so moving or renaming a file moves its
  strings. Check the catalogs after `nix run .#i18n-update`: it drops strings
  that no longer exist.
- A literal that looks like text but is not (a unit, a key name, a value that
  is compared) ends its line with `// i18n: not text`, or has the marker alone
  on the line above; it counts for that one line.
- For two or more values where one is a name (a device, a network, an app), use
  `fill(qsTr("%1 and %2"), values)` from `shell/services/i18n/fill.js`.
  Chained `.arg` lets a name containing `%2` take the next value, and QML
  strings take one value per `.arg`.

### Text in `.js` files, models and helpers

A `qsTr` result is only re-translated if a binding asked for it.

- A function may call `qsTr` when a binding calls it (`text: names.kind(x)`),
  `.pragma library` files included.
- Never store the result: a model built once, a value set in
  `Component.onCompleted` or by assignment keeps the old language. Store the
  key or the data and translate in the binding.
- A top level constant keeps the source with `QT_TR_NOOP("...")` and calls
  `qsTr(CONSTANT)` where it is shown, in the same file.
- Text from a helper process or another program is shown as it comes. To
  translate a known case, map its code to a `qsTr` string in QML.

### What stays in English or waits

- Error messages and toasts stored when they happen keep their language until
  they are raised again.
- The lock screen and greeter are separate processes that start the layer
  themselves. The lock follows the saved choice; the greeter runs as its own
  user, so it follows the system's locale. Without the module, or with a broken
  one, both show English and work as before.
- The wallpaper, Wallhaven and Workshop pages opened inside the Control center
  belong to areas not converted yet.
- What polkit and PAM say (their prompts and errors, the action after "%1 wants
  to") stays in their own language.
- `isla-night status` is for scripts and stays in English whatever the language.
- Times in the Control center are numeric (`HH:mm`). An area that shows month or
  day names must format them with the chosen language, not `Qt.locale()`:
  `I18n.locale`, or `chosen()` from `shell/services/i18n/locale.js` in a
  `.pragma library` file.
- Right to left layout is not checked.

### How it works

`shell/services/i18n/` loads `Isla.I18n` (`packages/isla-native/i18n/`) by URL.
It installs a `QTranslator` for the chosen catalog and retranslates the engine.
The catalogs are compiled by `lrelease` into the plugin. Without the module the
shell runs in English.

### Convert the next area

1. Mark its text, including what `shell/services/` shows for it.
2. Add its paths to `tools/i18n/areas.json`.
3. `node tools/i18n/text-check.mjs` lists what is left.
4. `nix run .#i18n-update`, then translate.
5. Add its pt-BR states to `tools/ui/i18n.mjs`, run `nix run .#ui-check`, and
   look at the new goldens for cut text.

### Gates

`nix build .#checks.x86_64-linux.i18n` fails when a catalog is not what
`lupdate` produces, when a translation's placeholders differ from the source's,
or when a translated area has a string outside `qsTr`.

The last check is a heuristic over string literals, not a parser. It does not
see:

- a single lowercase word passed to a call other than `toast`, kept in an array
  or object, or assigned to a name other than `text`, `title`, `sub`, `label`,
  `error`, `message`, `hint`, `caption` or `placeholder`;
- a lowercase word next to a comparison;
- a single letter with no space around it (`n + "h"`);
- text that reaches QML from a helper process.

Look at the screenshots too.
`checks.x86_64-linux.isla-native` tests the module and the locale
fallback, and `ui-check` switches the language in a running shell and back.

## Strings left

From `node tools/i18n/estimate.mjs` (2026-12-22), for the rollout in issue #8.
Rough: the heuristic counts some identifiers and demo data as text.

| Area | Directories | Strings |
|---|---|---|
| Games, Focus, Appearance and Wallpaper pages | `apps/settings/pages/{games,focus}`, `appearance`, `wallpaper`, `services/{focus,wallpaper}` | 450 |
| Lock screen and greeter | `lock`, `services/lock`, `services/greeter` | 65 |
| Files, Mail and Calendar | `apps/files`, `apps/mail`, `apps/calendar` | 1710 |
| Everything else | Spotify (480), Viewer, the rest | 1700 |
