# Isla's heavier checks for one system: the native QML modules' tests and the crates' sandboxed runs.
{ self, lib }:
system: pkgs:
let
  # Warnings fail here alone: a package built by a newer compiler, which may
  # warn about more, still installs.
  strict =
    package:
    package.overrideAttrs (old: {
      cmakeFlags = (old.cmakeFlags or [ ]) ++ [ (lib.cmakeBool "CMAKE_COMPILE_WARNING_AS_ERROR" true) ];
    });
  inherit (self.packages.${system}) isla-native isla-wallpaper-player;
in
{
  # Every native package compiles without a warning (the flags are in each
  # CMakeLists.txt). Isla.Motion takes its flags from here, on the stock Qt:
  # touching its files makes everyone rebuild QtWebEngine (docs/qt.md).
  native-warnings = pkgs.linkFarmFromDrvs "isla-native-warnings" [
    (strict isla-native)
    (strict (
      (pkgs.callPackage ../packages/isla-motion { }).overrideAttrs { CXXFLAGS = "-Wall -Wextra"; }
    ))
    (strict isla-wallpaper-player)
    (strict isla-wallpaper-player.headless)
  ];
  # Every isla-native module's tests (packages/isla-native/*/tests) in one
  # build, which compiles only the test programs and what they link: one
  # derivation per module compiled the whole package each time. A test
  # missing from `testTargets` fails, as ctest finds no program for it.
  #   emoji: parity and model, on the emoji list the shell reads. Parity
  #     compares about 8500 full result lists (about 90 s here), so its Qt
  #     Test watchdog is raised to 20 min in emoji/CMakeLists.txt.
  #   wave: the Cycle easing's spline lists as QML hands them over.
  #   i18n: the locale fallback and QML text following a language change.
  #   wallpaper: FenceWait (a dropped frame never fires, even on a reused fd
  #     number) and VideoFile (a Workshop video opens only beneath its item,
  #     through no symlink).
  #   viewer: the picture magic bytes and file caps (sparse files), and
  #     ViewPort's fit, zoom step, zoom at a point and pan clamp.
  isla-native = (strict isla-native).overrideAttrs (old: {
    pname = "isla-native-check";
    doCheck = true;
    cmakeFlags = old.cmakeFlags ++ [
      # The CMake hook picks Ninja only for Ninja's own build phase.
      "-GNinja"
      (lib.cmakeFeature "ISLA_EMOJI_TEST" old.passthru.emojiTest)
      (lib.cmakeFeature "ISLA_QT_QML" old.passthru.qtQml)
      (lib.cmakeBool "ISLA_I18N_TESTS" true)
      (lib.cmakeBool "ISLA_VIEWER_TESTS" true)
      (lib.cmakeBool "ISLA_WALLPAPER_TESTS" true)
      (lib.cmakeBool "ISLA_WAVE_TESTS" true)
    ];
    testTargets = [
      "cycletest"
      "emojimodeltest"
      "emojiparity"
      "fencewaittest"
      "picturefiletest"
      "portmathtest"
      "translatortest"
      "videofiletest"
    ];
    buildPhase = ''
      ninja -j "$NIX_BUILD_CORES" $testTargets
    '';
    checkPhase = ''
      ctest --output-on-failure --no-tests=error -j "$NIX_BUILD_CORES"
    '';
    installPhase = "touch $out";
  });
  # isla-wallpaper-player's libFuzzer harness over the packet checks,
  # its Session state machine, real fd passing through receive() and
  # Isla's intake machines, fixed seed and run count (about a
  # minute); its log is the output.
  isla-wallpaper-player-fuzz = strict isla-wallpaper-player.fuzz;
  # isla-files' thumbnail sandbox (src/thumbs/sandbox/): hostile stub
  # tools' escapes, exec and memory and thread bombs all fail, a run
  # the jail never confirmed is refused, and mp4, webm, mkv and PDF
  # thumbnails come out through bubblewrap, Landlock and seccomp. They
  # need user namespaces in the build, so the package's own build
  # skips them (#[ignore]).
  isla-files-sandbox = self.packages.${system}.isla-files.overrideAttrs (old: {
    pname = "isla-files-sandbox-check";
    nativeCheckInputs = (old.nativeCheckInputs or [ ]) ++ [
      pkgs.bubblewrap
      pkgs.ffmpeg-headless
      pkgs.poppler-utils
      pkgs.python3
    ];
    checkFlags = (old.checkFlags or [ ]) ++ [
      "--include-ignored"
      "thumbs::"
    ];
  });
}
