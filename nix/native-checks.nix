# Isla's heavier checks for one system: the native QML modules' tests and the crates' sandboxed runs.
{ self, lib }:
system: pkgs: {
  # Isla.Emoji's parity and model tests (packages/isla-native/emoji/
  # tests) on the emoji list the shell reads; CI builds it by name.
  # The parity test's one function compares about 8500 full result
  # lists (about 90 s here), so its Qt Test watchdog is raised to
  # 20 min in emoji/CMakeLists.txt, for that test only.
  isla-native-emoji = self.packages.${system}.isla-native.overrideAttrs (old: {
    pname = "isla-native-emoji-check";
    doCheck = true;
    cmakeFlags = old.cmakeFlags ++ [ (lib.cmakeFeature "ISLA_EMOJI_TEST" old.passthru.emojiTest) ];
  });
  # Isla.Wave's Cycle easing test (packages/isla-native/wave/tests):
  # spline lists as QML hands them over, list<real> properties
  # included. CI builds it by name.
  isla-native-wave = self.packages.${system}.isla-native.overrideAttrs (old: {
    pname = "isla-native-wave-check";
    doCheck = true;
    cmakeFlags = old.cmakeFlags ++ [
      (lib.cmakeBool "ISLA_WAVE_TESTS" true)
      (lib.cmakeFeature "ISLA_QT_QML" old.passthru.qtQml)
    ];
  });
  # Isla.I18n's tests (packages/isla-native/i18n/tests): the locale
  # fallback and QML text following a language change.
  isla-native-i18n = self.packages.${system}.isla-native.overrideAttrs (old: {
    pname = "isla-native-i18n-check";
    doCheck = true;
    cmakeFlags = old.cmakeFlags ++ [
      (lib.cmakeBool "ISLA_I18N_TESTS" true)
      (lib.cmakeFeature "ISLA_QT_QML" old.passthru.qtQml)
    ];
  });
  # Isla.Wallpaper's tests (packages/isla-native/wallpaper/tests):
  # FenceWait (a dropped frame never fires, even on a reused fd
  # number) and VideoFile (a Workshop video opens only beneath its
  # item, through no symlink).
  isla-native-wallpaper = self.packages.${system}.isla-native.overrideAttrs (old: {
    pname = "isla-native-wallpaper-check";
    doCheck = true;
    cmakeFlags = old.cmakeFlags ++ [ (lib.cmakeBool "ISLA_WALLPAPER_TESTS" true) ];
  });
  # Isla.Viewer's tests (packages/isla-native/viewer/tests): the
  # picture magic bytes and the viewer's file caps (sparse files),
  # and ViewPort's fit, zoom step, zoom at a point and pan clamp.
  isla-native-viewer = self.packages.${system}.isla-native.overrideAttrs (old: {
    pname = "isla-native-viewer-check";
    doCheck = true;
    cmakeFlags = old.cmakeFlags ++ [ (lib.cmakeBool "ISLA_VIEWER_TESTS" true) ];
  });
  # isla-wallpaper-player's libFuzzer harness over the packet checks,
  # its Session state machine, real fd passing through receive() and
  # Isla's intake machines, fixed seed and run count (about a
  # minute); its log is the output.
  isla-wallpaper-player-fuzz = self.packages.${system}.isla-wallpaper-player.fuzz;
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
