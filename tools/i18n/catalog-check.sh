# Fails when a catalog is behind the sources: catalog-check.sh, run from the repo's root.
# $LUPDATE names Qt's lupdate.
# shellcheck shell=bash
set -eu

catalogs=packages/isla-native/i18n/catalogs
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cp "$catalogs"/isla_*.ts "$work"
chmod u+w "$work"/*
bash tools/i18n/lupdate.sh "$work" >"$work/log" 2>&1 || {
  cat "$work/log"
  exit 1
}
rm "$work/log"
if ! diff -ru "$catalogs" "$work"; then
  echo "The catalogs are behind the sources: run nix run .#i18n-update and commit them."
  exit 1
fi
echo "Every catalog is up to date."
