# isla-site: the landing page as deployed, bundled by site/build.sh.
# One css and one js file per area, plus the page, fonts, images and art.
# Rooted at the repo, not site/: build.sh writes llms.txt's feature
# registry from the shell's own features.js, texts and Glyphs.qml, so the build (and
# the `site` flake check) fails when the registry stops parsing. framebudget
# comes from site/package-lock.json through importNpmLock, each tarball
# fetched by the integrity hash the lockfile pins. Both JSON files are read
# from the repo, not a store path, so evaluating needs no build
# (`nix flake check --no-build`).
{
  lib,
  stdenvNoCC,
  esbuild,
  nodejs,
  nodejs-slim,
  importNpmLock,
}:

let
  root = ../..;
  site = root + "/site";
  nodeModules = importNpmLock.buildNodeModules {
    package = lib.importJSON (site + "/package.json");
    packageLock = lib.importJSON (site + "/package-lock.json");
    inherit nodejs;
  };
in
stdenvNoCC.mkDerivation {
  pname = "isla-site";
  version = "0";

  src = lib.fileset.toSource {
    inherit root;
    fileset = lib.fileset.unions [
      (site + "/build.sh")
      (site + "/lib")
      (site + "/registry.sh")
      (site + "/registry-check.js")
      (site + "/package.json")
      (site + "/package-lock.json")
      (site + "/index.html")
      (site + "/docs.html")
      (site + "/privacy.html")
      (site + "/pages")
      (site + "/partials")
      (site + "/i18n")
      (site + "/assets")
      (site + "/art")
      (site + "/llms")
      (root + "/shell/services/guide/features.js")
      (root + "/shell/services/guide/feature-list.js")
      (root + "/packages/isla-native/i18n/text/en/guide.json")
      (root + "/shell/services/state/Glyphs.qml")
      (root + "/shell/services/state/GlyphsBase.qml")
      (root + "/shell/services/state/GlyphsPages.qml")
    ];
  };

  nativeBuildInputs = [
    esbuild
    nodejs-slim
  ];

  dontConfigure = true;
  dontFixup = true;

  buildPhase = ''
    runHook preBuild
    patchShebangs site/build.sh site/registry.sh
    ln -s ${nodeModules}/node_modules site/node_modules
    site/build.sh "$out"
    runHook postBuild
  '';

  dontInstall = true;

  meta.description = "The islaOS landing page, bundled for deploy";
}
