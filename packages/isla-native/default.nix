# isla-native: Isla's C++ QML modules that live outside Quickshell's build, one directory per module.
#
# Their tests run only in the flake check isla-native; passthru.emojiTest is
# the file both the emoji search's test and the shell read.
#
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
  python3,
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
    # Turns i18n's text files into Qt's catalogs.
    python3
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
  # module, not just its own. The flake check isla-native
  # (nix/native-checks.nix) turns every module's on.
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
