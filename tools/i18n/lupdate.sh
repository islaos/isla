# Refreshes every catalog from the shell's qsTr calls: lupdate.sh <catalog dir>, run from the repo's root.
# $LUPDATE names Qt's lupdate. English holds only the plural forms.
# shellcheck shell=bash
set -eu

# The pages' injected scripts (apps/<app>/web/) hold no shell text; apps/web/ is the shell's own.
sources=$(mktemp)
trap 'rm -f "$sources"' EXIT
find shell \( -name '*.qml' -o -name '*.js' \) -not -path 'shell/apps/*/web/*' | LC_ALL=C sort >"$sources"

for catalog in "$1"/isla_*.ts; do
  plural=()
  [[ $catalog == */isla_en.ts ]] && plural=(-pluralonly)
  "${LUPDATE:-lupdate}" "${plural[@]}" -locations none -no-obsolete "@$sources" -ts "$catalog"
done
