# isla-site: the landing page as deployed, bundled by site/build.sh.
# One css and one js file per area, plus the page, fonts, images and art.
{
  lib,
  stdenvNoCC,
  esbuild,
}:

let
  site = ../../site;
in
stdenvNoCC.mkDerivation {
  pname = "isla-site";
  version = "0";

  src = lib.fileset.toSource {
    root = site;
    fileset = lib.fileset.unions [
      (site + "/build.sh")
      (site + "/index.html")
      (site + "/favicon.ico")
      (site + "/assets")
      (site + "/art")
    ];
  };

  nativeBuildInputs = [ esbuild ];

  dontConfigure = true;
  dontFixup = true;

  buildPhase = ''
    runHook preBuild
    patchShebangs build.sh
    ./build.sh "$out"
    runHook postBuild
  '';

  dontInstall = true;

  meta.description = "The Isla landing page, bundled for deploy";
}
