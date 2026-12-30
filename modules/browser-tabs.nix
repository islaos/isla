# The Isla Tabs extension (packages/isla-tabs) in Chrome and Chromium, by policy, with the host it talks to.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.modules.isla;
  islaTabs = pkgs.callPackage ../packages/isla-tabs { };
  filesFor = browser: {
    "${browser}/policies/managed/isla-tabs.json".text = builtins.toJSON {
      ExtensionInstallForcelist = [ "${islaTabs.extensionId};file://${islaTabs}/update.xml" ];
    };
    "${browser}/native-messaging-hosts/org.islaos.tabs.json".source =
      "${islaTabs}/native-messaging-hosts/org.islaos.tabs.json";
  };
in
{
  # A policy, because Chrome takes an extension from outside its store no
  # other way. Another ExtensionInstallForcelist on the host
  # (programs.chromium.extensions) does not merge with this one.
  options.modules.isla.browserTabs.enable = lib.mkEnableOption ''
    the Isla Tabs extension in Chrome and Chromium, so a click on what plays
    goes to its tab and every playing tab is listed. It hands the island the
    titles and sites of the tabs that play'';

  config = lib.mkIf (cfg.enable && cfg.browserTabs.enable) {
    environment.etc = lib.mkMerge (
      map filesFor [
        "opt/chrome"
        "chromium"
      ]
    );
  };
}
