# Checks of what plays: the Isla Tabs host and package, and the shell's list of sources.
pkgs: {
  # isla-tabs: the host between a fake browser and a fake island, and the
  # packed extension's id.
  tabs-tests =
    pkgs.runCommand "isla-tabs-tests"
      {
        nativeBuildInputs = [ pkgs.python3 ];
        ISLA_TABS = pkgs.callPackage ../../packages/isla-tabs { };
      }
      ''
        python3 -B -m unittest discover -s ${../../packages/isla-tabs/tests} >$out 2>&1 || { cat $out; exit 1; }
        cat $out
      '';
  # What plays, from fake players and tabs (shell/services/system/media).
  media-sources =
    pkgs.runCommand "isla-media-sources-check" { nativeBuildInputs = [ pkgs.nodejs-slim ]; }
      ''
        mkdir -p shell/services/system/media/sources tools/media
        cp ${../../shell/services/system/media/sources/sources.js} shell/services/system/media/sources/sources.js
        cp ${../../tools/media/sources-test.mjs} tools/media/sources-test.mjs
        node --test tools/media/sources-test.mjs >$out || { cat $out; exit 1; }
        cat $out
      '';
}
