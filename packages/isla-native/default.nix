# isla-native: Isla's C++ QML modules that live outside Quickshell's build,
# one directory per module (graph/: Isla.Graph, the System glance's live
# graphs, drawn by the scene graph, never a Canvas; fade/: Isla.Fade, the
# theme's color crossfade; ink/: Isla.Ink, Annotate's strokes as scene
# graph geometry and its PNG export; text/: Isla.Text, the Scratchpad's
# line height and raw text; playback/: Isla.Playback, Spotify's playback
# clock, lyric timeline and the items they move per frame in C++;
# probe/: Isla.Probe,
# dev only, the pointer handlers an item holds). A new module is a new
# directory plus its add_subdirectory line in CMakeLists.txt.
# Outside isla-motion and quickshell-webengine on purpose: a change to
# either would rebuild Quickshell against the patched QtWebEngine's dev
# output, which the binary cache does not hold (a Chromium build). flake.nix
# builds this on nixpkgs-isla's stock Qt (the same 6.11 as Isla's patched
# scope, whose libraries the running shell has already loaded under the
# same sonames) and with the consumer's Qt for qmllint; modules/home.nix
# puts it on the shell's QML_IMPORT_PATH.
{
  lib,
  stdenv,
  cmake,
  ninja,
  qt6,
}:

stdenv.mkDerivation {
  pname = "isla-native";
  version = "1.0";

  # Every file but this one: a module's shaders or QML files come along.
  src = lib.fileset.toSource {
    root = ./.;
    fileset = lib.fileset.difference ./. ./default.nix;
  };

  nativeBuildInputs = [
    cmake
    ninja
  ];
  buildInputs = [
    qt6.qtbase
    qt6.qtdeclarative
  ];
  dontWrapQtApps = true;

  cmakeFlags = [ (lib.cmakeFeature "QML_INSTALL_DIR" qt6.qtbase.qtQmlPrefix) ];
}
