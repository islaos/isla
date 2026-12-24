# modules.isla.settings checked against the keys the shell saves (IslaSettings.qml): an unknown key, a runtime one or a value of the wrong type is an error.
{ lib }:
value:
let
  # What the shell records about itself, not the user's to choose. appsOff
  # and appsOriginal are modules.isla.apps's.
  runtime = [
    "whatsappRunning"
    "slackRunning"
    "discordRunning"
    "telegramRunning"
    "ytmusicRunning"
    "gameRestore"
    "guideSeen"
    "calendarSetUp"
    "appsOff"
    "appsOriginal"
  ];
  declared = lib.listToAttrs (
    lib.concatMap (
      line:
      let
        m = builtins.match "[[:space:]]*property (bool|int|real|string|var) ([A-Za-z0-9]+):.*" line;
      in
      lib.optional (m != null) (lib.nameValuePair (builtins.elemAt m 1) (builtins.head m))
    ) (lib.splitString "\n" (builtins.readFile ../../shell/services/state/IslaSettings.qml))
  );
  known = removeAttrs declared runtime;
  fits = {
    bool = builtins.isBool;
    int = builtins.isInt;
    real = v: builtins.isInt v || builtins.isFloat v;
    string = builtins.isString;
    var = _: true;
  };
  unknown = builtins.filter (n: !(known ? ${n})) (builtins.attrNames value);
in
if unknown != [ ] then
  throw "modules.isla.settings: unknown key ${lib.concatStringsSep ", " unknown}. Valid keys: ${lib.concatStringsSep ", " (builtins.attrNames known)}."
else
  lib.mapAttrs (
    name: v:
    if fits.${known.${name}} v then
      v
    else
      throw "modules.isla.settings.${name} must be a ${known.${name}} value."
  ) value
