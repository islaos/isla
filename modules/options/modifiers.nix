# A key combination with its modifiers in the four names binds.nix's `combo` knows, from every spelling Hyprland takes; an error for any other.
{ lib }:
let
  modifiers = {
    SUPER = "SUPER";
    WIN = "SUPER";
    LOGO = "SUPER";
    MOD4 = "SUPER";
    META = "SUPER";
    CTRL = "CTRL";
    CONTROL = "CTRL";
    ALT = "ALT";
    MOD1 = "ALT";
    SHIFT = "SHIFT";
  };
in
option: name: key:
let
  parts = lib.splitString " + " key;
  modifier =
    m:
    modifiers.${lib.toUpper m}
    or (throw ''${option}.${name}: "${m}" in "${key}" is not a modifier; use SUPER, CTRL, ALT or SHIFT.'');
in
lib.concatStringsSep " + " (map modifier (lib.init parts) ++ [ (lib.last parts) ])
