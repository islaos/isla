# isla-wallpaper-player: decodes a video wallpaper outside the shell, in
# bubblewrap with its own seccomp filter, and hands Isla frames as dmabufs
# (or a memfd) over a socket (PROTOCOL.md). C++ on libmpv and EGL, no Qt.
# flake.nix builds it on nixpkgs-isla, whose mpv-unwrapped the spike
# measured. passthru.headless is the test tools' build (never in the
# player's output): the headless client (Isla's side of the protocol,
# nothing on screen) for tools/soak.sh and tools/wallpaper/rapl-decode.sh,
# and the flood test player (bin/isla-wallpaper-flood-frames and
# -flood-log); passthru.flood is the same build with the frame flood as
# its main program; passthru.fuzz the fuzz check's build.
{
  lib,
  stdenv,
  clangStdenv,
  cmake,
  ninja,
  pkg-config,
  mpv-unwrapped,
  libglvnd,
  libseccomp,
}:

let
  # Every file but this one and the shell tools (not part of the build).
  src = lib.fileset.toSource {
    root = ./.;
    fileset = lib.fileset.difference ./. (
      lib.fileset.unions [
        ./default.nix
        (lib.fileset.fileFilter (file: file.hasExt "sh") ./tools)
      ]
    );
  };

  player = stdenv.mkDerivation {
    pname = "isla-wallpaper-player";
    version = "1.0";
    inherit src;

    nativeBuildInputs = [
      cmake
      ninja
      pkg-config
    ];
    buildInputs = [
      mpv-unwrapped
      libglvnd
      libseccomp
    ];

    # No tests here: the fuzz check is flake.nix's isla-wallpaper-player-fuzz.
    doCheck = false;

    passthru = { inherit headless flood fuzz; };

    meta = {
      description = "Isla's sandboxed decoder for video wallpapers and the viewer's pictures and videos";
      mainProgram = "isla-wallpaper-player";
      platforms = lib.platforms.linux;
    };
  };

  # The test tools alone: the headless client and the flood player.
  headless = player.overrideAttrs {
    pname = "isla-wallpaper-headless";
    buildInputs = [ libglvnd ];
    cmakeFlags = [
      (lib.cmakeBool "ISLA_PLAYER_BUILD" false)
      (lib.cmakeBool "ISLA_PLAYER_TOOLS" true)
    ];
    passthru = { };
    meta.mainProgram = "isla-wallpaper-headless";
  };
  # The same build; lib.getExe gives the frame flood (Isla's
  # ISLA_WALLPAPER_PLAYER in the sandbox).
  flood = headless.overrideAttrs { meta.mainProgram = "isla-wallpaper-flood-frames"; };

  # libFuzzer needs clang. The check phase runs the harness with a fixed
  # seed and run count and the seccomp metadata test (fuzz/CMakeLists.txt);
  # the output is their log.
  fuzz = clangStdenv.mkDerivation {
    pname = "isla-wallpaper-player-fuzz";
    version = "1.0";
    inherit src;
    nativeBuildInputs = [
      cmake
      ninja
      pkg-config
    ];
    # libseccomp: the seccomp metadata test, which runs the real filter.
    buildInputs = [ libseccomp ];
    cmakeFlags = [
      (lib.cmakeBool "ISLA_PLAYER_BUILD" false)
      (lib.cmakeBool "ISLA_PLAYER_FUZZ" true)
    ];
    # ASan and libFuzzer do not mix with the fortify hardening's wrappers.
    hardeningDisable = [ "fortify" ];
    doCheck = true;
    checkPhase = ''
      runHook preCheck
      set -o pipefail
      ctest --output-on-failure --verbose | tee fuzz.log
      runHook postCheck
    '';
    installPhase = ''
      mkdir -p $out
      cp fuzz.log $out/
    '';
  };
in
player
