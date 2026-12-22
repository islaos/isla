# isla-native: Isla's C++ QML modules that live outside Quickshell's build,
# one directory per module (graph/: Isla.Graph, the System glance's live
# graphs, drawn by the scene graph, never a Canvas; fade/: Isla.Fade, the
# theme's color crossfade; ink/: Isla.Ink, Annotate's strokes as scene
# graph geometry and its PNG export; text/: Isla.Text, the Scratchpad's
# line height and raw text; playback/: Isla.Playback, Spotify's playback
# clock, lyric timeline and the items they move per frame in C++; scroll/:
# Isla.Scroll, the long lists' row window and scroll thumb, followed in C++;
# emoji/: Isla.Emoji, the launcher's emoji search, whose tests run only in
# the flake check isla-native-emoji (passthru.emojiTest is the file both
# the check and the shell read); wave/: Isla.Wave, loops, waves, springs
# and tweens written straight into QML properties on one window's frames, so they run
# no script per frame and wake no other window (its tests: the flake check
# isla-native-wave); probe/: Isla.Probe, dev only, the pointer handlers an
# item holds; wallpaper/: Isla.Wallpaper, the moving wallpapers' posters
# (their clock is Isla.Wave's ShaderClock), the built-in shaders compiled
# to .qsb by qtshadertools' qsb at build time, and the video wallpaper's
# items, which run the sandboxed isla-wallpaper-player and import its
# frames (EGL dmabufs); they compile the player's protocol from
# ../isla-wallpaper-player/proto); viewer/: Isla.Viewer, Isla Viewer's
# pictures and videos through the same player's View and Watch modes
# (sharing the wallpaper's video client and Isla.Wave's WindowClock as
# static libraries with hidden symbols), its sound as raw PCM played by
# QtMultimedia's QAudioSink (nothing else of QtMultimedia is used), zoom
# and pan, the minimap and the seek bar's position (its tests: the flake
# check isla-native-viewer).
# i18n/: Isla.I18n, the translation catalogs and the type that installs one
# (docs/i18n/README.md; its tests: the flake check isla-native-i18n).
# A new module is a new directory plus its add_subdirectory line in
# CMakeLists.txt.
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
  libGL,
  unicode-emoji,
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
    qt6.qttools
  ];
  buildInputs = [
    qt6.qtbase
    qt6.qtdeclarative
    qt6.qtshadertools
    qt6.qtmultimedia
    libGL
  ];
  dontWrapQtApps = true;

  # No tests here: a switch builds this, and a failing test would cost every
  # module, not just its own. flake.nix's isla-native-emoji check turns the
  # check phase on with ISLA_EMOJI_TEST set to emojiTest.
  doCheck = false;

  cmakeFlags = [
    (lib.cmakeFeature "QML_INSTALL_DIR" qt6.qtbase.qtQmlPrefix)
    (lib.cmakeFeature "ISLA_WALLPAPER_PROTO" "${../isla-wallpaper-player/proto}")
  ];

  # The emoji list Isla.Emoji searches: the shell's ISLA_EMOJI_TEST
  # (modules/home.nix) and the file the check tests, one store path.
  passthru.emojiTest = "${unicode-emoji}/share/unicode/emoji/emoji-test.txt";
  # Qt's own QML modules, for the Isla.Wave check's QML (flake.nix).
  passthru.qtQml = "${qt6.qtdeclarative}/${qt6.qtbase.qtQmlPrefix}";
}
