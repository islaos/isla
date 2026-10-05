# The quality checker as one command, `quality`, with every tool it calls.
# Without qmlImportPaths and clippyReports it only runs `quality --fast`
# (the pre-commit hook); the full app gets both from the flake.
{
  lib,
  writeShellApplication,
  python3,
  git,
  tokei,
  statix,
  deadnix,
  shellcheck,
  nixfmt,
  cargo,
  rustfmt,
  qt6,
  qmlImportPaths ? [ ],
  clippyReports ? { },
}:
let
  src = lib.fileset.toSource {
    root = ./.;
    fileset = lib.fileset.fileFilter (file: file.hasExt "py") ./.;
  };
in
writeShellApplication {
  name = "quality";
  runtimeInputs = [
    (python3.withPackages (ps: [ ps.lizard ]))
    git
    tokei
    statix
    deadnix
    shellcheck
    nixfmt
    cargo
    rustfmt
  ]
  ++ lib.optional (qmlImportPaths != [ ]) qt6.qtdeclarative;
  runtimeEnv = {
    QUALITY_QML_IMPORT_PATHS = lib.concatStringsSep ":" qmlImportPaths;
    QUALITY_CLIPPY_REPORTS = lib.concatStringsSep ";" (
      lib.mapAttrsToList (crate: report: "${crate}=${report}") clippyReports
    );
  };
  text = ''
    exec python3 ${src}/check.py "$@"
  '';
  meta.description = "Isla quality gates: structure rules and linters, ratcheted";
}
