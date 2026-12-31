# isla-native/i18n

`Isla.I18n`: the shell's texts and the QML type that shows them in the chosen language.

One folder per language in `text/`, one JSON file per area. How to edit them, add a language or add a key: [`docs/i18n`](../../../docs/i18n/README.md).

<!-- pages:start -->

## Small folders

- `tests/`: The locale fallback, and a QML file retranslated with a test catalog.
- `text/`: Every text of the shell: one folder per language, one JSON file per area.

## Files

- `build_catalogs.py`: Turns the text files into Qt's catalogs: build_catalogs.py <text dir> <output dir>, isla_<language>.ts for lrelease.
- `src/locales.cpp`: Isla.I18n's locale fallback: "pt_BR.UTF-8" tries pt_BR, pt, then en.
- `src/locales.h`: Which catalog a language choice loads: the pure part of Isla.I18n.
- `src/translator.cpp`: Isla.I18n's Translator: loads the picked catalog and reruns the engine's bindings.
- `src/translator.h`: The QML type that installs one catalog's QTranslator and retranslates its engine.

<!-- pages:end -->
