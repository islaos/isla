# Translating Isla

Every text of the shell is in a file, one folder per language:

```
packages/isla-native/i18n/text/en/calendar.json      the source
packages/isla-native/i18n/text/pt-BR/calendar.json   the same keys, in Portuguese
```

The code holds only keys. CI fails when a language lacks a key, has one too
many, or changes a placeholder, so no language is ever half translated.

The language is picked in Settings (Super+Shift+comma), Island settings,
Language. `System`, the default, follows `LC_ALL`, `LC_MESSAGES` or `LANG`:
`pt_BR` tries `pt_BR`, then `pt`, then English. A change applies at once.

A plugin brings its own `i18n/` files in the same format
([docs/plugins](../plugins/README.md)). What an external tool prints (a
recorder's log, a Tailscale message) is shown as it comes.

## For translators

No QML needed: edit the JSON files.

```json
{
  "lock.passwordField.unlock": "Unlock",
  "@lock.passwordField.unlock": "Verb, on the button beside the password.",
  "lock.words.nNotificationSHidden": {
    "one": "%n notification hidden",
    "other": "%n notifications hidden"
  }
}
```

- A key is `area.file.text`: the area is the JSON file, the middle part is the
  file that shows it.
- `"@key"` is a note for you. Notes are only in English; do not copy them.
- Keep `%1`, `%2` and `%n` exactly; you may move them in the sentence.
- A plural has the forms `one` and `other`.
- Keep it short: the island is small and long text gets cut. Write what a
  desktop system in your language would say, not a word for word rendering.
- Brands, units and key names stay as they are.

### Add a language

1. Copy `text/en` to `text/<code>` (`es`, or `pt-PT` for a regional variant).
2. Translate the values and delete the `"@..."` notes.
3. `git add` the folder (Nix only builds files git knows).

It then appears in the language list by itself.

### Test

```bash
nix build .#checks.x86_64-linux.i18n -L
nix run .#isla-sandbox -- start ./shell --env LC_ALL= --env LC_MESSAGES=pt_BR.UTF-8
```

Run the `export ISLA_SANDBOX=...` line it prints, then
`nix run .#isla-sandbox -- qs ipc call isla openControl network` and
`nix run .#isla-sandbox -- shot DP-2 shot.png` (see `docs/sandbox.md`). After
an edit, `stop` and start again. Look for cut or overlapping text.

## For developers

### Add text

Write it in the area's file in every language, then use the key:

```qml
text: qsTrId("control.bluetoothPage.turnOnToUse").arg(name)
text: qsTrId("control.bluetoothPage.devices", count)
```

- Whole sentences with `%1` placeholders. Never join translated pieces.
- Plurals use `%n` and a count, never a ternary.
- Add an `"@key"` note to a short or ambiguous text.
- A key nobody uses fails CI: delete it with the code.
- `qsTrId("en:" + key)` is the English text in any language, for a search that
  must also find a thing by its English name.
- A literal that looks like text but is not (a unit, a key name, a value that
  is compared) ends its line with `// i18n: not text`, or has the marker alone
  on the line above; it counts for that one line.
- For two or more values where one is a name (a device, a network, an app), use
  `fill(qsTrId(key), values)` from `shell/services/i18n/fill.js`.
  Chained `.arg` lets a name containing `%2` take the next value, and QML
  strings take one value per `.arg`.

### Text in `.js` files, models and helpers

A `qsTrId` result is only re-translated if a binding asked for it.

- A function may call `qsTrId` when a binding calls it (`text: names.kind(x)`),
  `.pragma library` files included.
- Never store the result: a model built once, a value set in
  `Component.onCompleted` or by assignment keeps the old language. Store the
  key or the data and translate in the binding.
- A top level constant or table keeps the key with `QT_TRID_NOOP("...")` and
  calls `qsTrId(CONSTANT)` where it is shown.
- Text from a helper process or another program is shown as it comes. To
  translate a known case, map its code to a key in QML.

### What stays in English

- Error messages and toasts stored when they happen keep their language until
  they are raised again.
- The lock screen and greeter are separate processes that start the layer
  themselves. The lock follows the saved choice; the greeter runs as its own
  user, so it follows the system's locale. Without the module both show keys and
  still work.
- What polkit and PAM say (their prompts and errors, the action after "%1 wants
  to") stays in their own language.
- `isla-night status` is for scripts and stays in English whatever the language.
- Times in the Control center are numeric (`HH:mm`). An area that shows month or
  day names must format them with the chosen language, not `Qt.locale()`:
  `I18n.locale`, or `chosen()` from `shell/services/i18n/locale.js` in a
  `.pragma library` file.
- Right to left layout is not checked.

### How it works

At build time `packages/isla-native/i18n/build_catalogs.py` turns the JSON files
into Qt catalogs, which `lrelease` compiles into the `Isla.I18n` module.
`shell/services/i18n/` loads it by URL, installs a `QTranslator` for the chosen
language and retranslates the engine. Without the module the shell runs, but
shows keys: `nix run .#isla-sandbox` brings the checkout's.

### Gates

`nix build .#checks.x86_64-linux.i18n` fails when:

- the languages do not have the same keys, placeholders and plurals
  (`tools/i18n/keys_check.py`, with the rules plugins are held to);
- the shell uses a key that is in no file, or a file has a key nobody uses;
- the shell holds text instead of a key (`tools/i18n/text-check.mjs`), except
  in the paths of `tools/i18n/skipped.json`: development tools, demo names and
  the code injected in web pages.

The last one is a heuristic over string literals, not a parser. It does not
see:

- a single lowercase word passed to a call other than `toast`, kept in an array
  or object, or assigned to a name other than `text`, `title`, `sub`, `label`,
  `error`, `message`, `hint`, `caption` or `placeholder`;
- a lowercase word next to a comparison;
- a single letter with no space around it (`n + "h"`);
- text that reaches QML from a helper process.

Look at the screenshots too: `tools/ui/i18n.mjs` lists the pt-BR states
`ui-check` compares, and `ui-check` switches the language in a running shell
and back. `checks.x86_64-linux.isla-native` tests the module and the locale
fallback.
