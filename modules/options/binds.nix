# Keybinds by action name, shared by Isla's Home Manager module and islaOS's base binds: the actions read from a Lua bind table, the option type, name and key checks, and the Lua values handed back to it.
{ lib }:
let
  normal = import ./modifiers.nix { inherit lib; };
  # Every `bind("name", { "KEYS", ... }` line of `file`: { name = [ keys ]; }.
  actions =
    file:
    lib.listToAttrs (
      lib.concatMap (
        line:
        let
          m = builtins.match ''[[:space:]]*(local [a-z_]+ = |binds\()?bind\("([A-Za-z0-9]+)", \{([^}]*)}.*'' line;
        in
        lib.optional (m != null) (
          lib.nameValuePair (builtins.elemAt m 1) (
            map builtins.head (
              builtins.filter builtins.isList (builtins.split ''"([^"]*)"'' (builtins.elemAt m 2))
            )
          )
        )
      ) (lib.splitString "\n" (builtins.readFile file))
    );

  type = lib.types.attrsOf (
    lib.types.nullOr (lib.types.either lib.types.str (lib.types.listOf lib.types.str))
  );

  # { name = [ keys ]; } of the configured `value`, or an error naming
  # what is wrong: an unknown action, or a key Hyprland could not read.
  check =
    option: known: value:
    let
      unknown = builtins.filter (n: !(known ? ${n})) (builtins.attrNames value);
      list = v: if v == null then [ ] else lib.toList v;
      valid = key: builtins.match "[A-Za-z0-9_:]+( \\+ [A-Za-z0-9_:]+)*" key != null;
      checked =
        name: v:
        map (
          key:
          if valid key then
            normal option name key
          else
            throw ''${option}.${name}: "${key}" is not a key combination; write it as "SUPER + SHIFT + A".''
        ) (list v);
    in
    if unknown != [ ] then
      throw "${option}: unknown action ${lib.concatStringsSep ", " unknown}. Valid actions: ${lib.concatStringsSep ", " (builtins.attrNames known)}."
    else
      lib.mapAttrs checked value;

  luaString = builtins.toJSON;
  luaKeys =
    keys:
    "{ "
    + lib.concatStringsSep ", " (
      lib.mapAttrsToList (n: v: "[${luaString n}] = { ${lib.concatMapStringsSep ", " luaString v} }") keys
    )
    + " }";

  # "SUPER + SHIFT + A" as Features writes keys, "SUPER SHIFT, A"
  # (shell/services/guide/features.js); a lone Super tap is "SUPER, Super_L".
  combo =
    key:
    let
      parts = lib.splitString " + " key;
      last = lib.last parts;
      mods = lib.init parts;
      ordered = builtins.filter (m: builtins.elem m mods) [
        "SUPER"
        "CTRL"
        "ALT"
        "SHIFT"
      ];
    in
    if mods == [ ] && last == "Super_L" then
      "SUPER, Super_L"
    else
      "${lib.concatStringsSep " " ordered}, ${last}";
in
{
  inherit
    actions
    type
    check
    luaString
    luaKeys
    combo
    ;
}
