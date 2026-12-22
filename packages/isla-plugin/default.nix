# isla-plugin: the plugin CLI (install, enable, check) and the helpers' guard, see docs/plugins.
{
  lib,
  runCommand,
  makeWrapper,
  python3,
  gitMinimal,
}:
runCommand "isla-plugin"
  {
    nativeBuildInputs = [ makeWrapper ];
    meta.mainProgram = "isla-plugin";
  }
  ''
    mkdir -p $out/lib
    cp -r ${./islaplugin} $out/lib/islaplugin
    # git only clones, for `install <url>`; the user's own wins.
    makeWrapper ${lib.getExe python3} $out/bin/isla-plugin \
      --add-flags "-B -m islaplugin" \
      --set PYTHONPATH $out/lib \
      --suffix PATH : ${lib.makeBinPath [ gitMinimal ]}
  ''
