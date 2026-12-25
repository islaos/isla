# Packages the quality checker with the linters the repo's .quality.toml names.
# Optional: `qmlImportPaths` (QML dirs qmllint resolves imports against) and
# `clippyReports` (crate -> clippy JSON built offline by ./clippy.nix).
{
  pkgs,
  configFile,
  qmlImportPaths ? [ ],
  clippyReports ? { },
}:
let
  inherit (pkgs) lib;
  config = builtins.fromTOML (builtins.readFile configFile);
  toolsFor = {
    statix = [ pkgs.statix ];
    deadnix = [ pkgs.deadnix ];
    shellcheck = [ pkgs.shellcheck ];
    qmllint = [ pkgs.qt6.qtdeclarative ];
    qmlformat = [ pkgs.qt6.qtdeclarative ];
    clippy = [
      pkgs.cargo
      pkgs.clippy
      pkgs.rustc
    ];
    rustfmt = [
      pkgs.cargo
      pkgs.rustfmt
    ];
    ruff = [ pkgs.ruff ];
    ruff-format = [ pkgs.ruff ];
    shfmt = [ pkgs.shfmt ];
    stylua = [ pkgs.stylua ];
    prettier = [ pkgs.prettier ];
    clang-format = [ pkgs.clang-tools ];
  };
in
pkgs.writeShellApplication {
  name = "quality";
  runtimeInputs = [
    (pkgs.python3.withPackages (ps: [ ps.lizard ]))
    pkgs.tokei
    pkgs.git
  ]
  ++ lib.concatMap (linter: toolsFor.${linter}) (config.linters or [ ]);
  runtimeEnv = {
    QUALITY_QML_IMPORT_PATHS = lib.concatStringsSep ":" qmlImportPaths;
    QUALITY_CLIPPY_REPORTS = lib.concatStringsSep ";" (
      lib.mapAttrsToList (crate: report: "${crate}=${report}") clippyReports
    );
  };
  text = ''
    exec python3 -B ${./.}/main.py "$@"
  '';
}
