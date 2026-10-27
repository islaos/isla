# isla-site: the landing page as deployed, bundled by site/build.sh.
# One css and one js file per area, plus the page, fonts, images and art.
# Rooted at the repo, not site/: build.sh writes the explorer's feature
# registry from the shell's own features.js and Glyphs.qml, so the build (and
# the `site` flake check) fails when the registry stops parsing.
{
  lib,
  stdenvNoCC,
  esbuild,
  nodejs-slim,
}:

let
  root = ../..;
  site = root + "/site";
in
stdenvNoCC.mkDerivation {
  pname = "isla-site";
  version = "0";

  src = lib.fileset.toSource {
    inherit root;
    fileset = lib.fileset.unions [
      (site + "/build.sh")
      (site + "/registry.sh")
      (site + "/registry-check.js")
      (site + "/index.html")
      (site + "/favicon.ico")
      (site + "/assets")
      (site + "/art")
      (root + "/shell/services/guide/features.js")
      (root + "/shell/services/state/Glyphs.qml")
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
    site/build.sh "$out"
    runHook postBuild
  '';

  dontInstall = true;

  meta.description = "The islaOS landing page, bundled for deploy";
}
