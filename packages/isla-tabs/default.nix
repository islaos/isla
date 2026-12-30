# isla-tabs: the Isla Tabs browser extension, packed and signed, and the native messaging host that carries its words to the island.
{
  lib,
  runCommand,
  python3,
  writeText,
}:
let
  # From pack.py's key; the build fails when they differ.
  extensionId = "clihljombnehaonnfojmmdapjkifelff";
  hostName = "org.islaos.tabs";
in
runCommand "isla-tabs-1.0.0"
  {
    nativeBuildInputs = [ (python3.withPackages (ps: [ ps.cryptography ])) ];
    passthru = { inherit extensionId; };
    manifest = writeText "${hostName}.json" (
      builtins.toJSON {
        name = hostName;
        description = "Tells the Isla island which tabs play";
        path = "@out@/bin/isla-tabs-host";
        type = "stdio";
        allowed_origins = [ "chrome-extension://${extensionId}/" ];
      }
    );
    meta = {
      description = "Browser extension telling the Isla island shell which tabs play";
      platforms = lib.platforms.linux;
    };
  }
  ''
    python3 ${./pack.py} ${./extension} $out ${extensionId}
    mkdir -p $out/bin $out/native-messaging-hosts
    { echo "#!${python3.interpreter} -I"; cat ${./host.py}; } >$out/bin/isla-tabs-host
    chmod +x $out/bin/isla-tabs-host
    substitute $manifest $out/native-messaging-hosts/${hostName}.json --subst-var out
  ''
