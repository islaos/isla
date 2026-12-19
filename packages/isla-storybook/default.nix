# isla-storybook: Isla's component reference (storybook/), built to static
# files. Rooted at the repo, not storybook/: the stories read the shell's own
# theme scripts and QML defaults (shell/services/theme, Theme.qml) at build
# time, so the build (and the `storybook` flake check) fails when they stop
# loading. Dependencies come from storybook/package-lock.json through
# importNpmLock, each tarball fetched by the integrity hash the lockfile pins.
{
  lib,
  stdenvNoCC,
  nodejs,
  importNpmLock,
}:

let
  root = ../..;
  storybook = root + "/storybook";
  nodeModules = importNpmLock.buildNodeModules {
    package = lib.importJSON (storybook + "/package.json");
    packageLock = lib.importJSON (storybook + "/package-lock.json");
    inherit nodejs;
  };
in
stdenvNoCC.mkDerivation {
  pname = "isla-storybook";
  version = "0";

  src = lib.fileset.toSource {
    inherit root;
    fileset = lib.fileset.unions [
      (storybook + "/.storybook")
      (storybook + "/src")
      (storybook + "/public")
      (storybook + "/package.json")
      (storybook + "/package-lock.json")
      (root + "/shell/services/theme")
      (root + "/shell/services/state/Theme.qml")
    ];
  };

  nativeBuildInputs = [ nodejs ];

  dontConfigure = true;
  dontFixup = true;

  buildPhase = ''
    runHook preBuild
    cd storybook
    # A writable node_modules of links: Storybook and Vite keep their caches
    # in node_modules/.cache, which the store's copy cannot hold.
    mkdir node_modules
    ln -s ${nodeModules}/node_modules/* ${nodeModules}/node_modules/.bin node_modules/
    export HOME=$TMPDIR STORYBOOK_DISABLE_TELEMETRY=1
    node node_modules/storybook/dist/bin/dispatcher.js build --output-dir "$out" --disable-telemetry --quiet
    runHook postBuild
  '';

  dontInstall = true;

  meta.description = "Isla's component reference (Storybook), built to static files";
}
