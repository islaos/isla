# `nix fmt`: one command for every language that has a formatter; the quality gate checks the same ones.
pkgs:
pkgs.nixfmt-tree.override {
  runtimeInputs = [
    pkgs.clang-tools
    pkgs.prettier
    pkgs.qt6.qtdeclarative
    pkgs.ruff
    pkgs.shfmt
    pkgs.stylua
  ];
  settings.formatter = {
    clang-format = {
      command = "clang-format";
      options = [ "-i" ];
      includes = [
        "*.c"
        "*.cpp"
        "*.frag"
        "*.h"
      ];
    };
    ruff-imports = {
      command = "ruff";
      options = [
        "check"
        "--no-cache"
        "--fix"
        "--select=I"
      ];
      includes = [ "*.py" ];
      priority = 1;
    };
    ruff-format = {
      command = "ruff";
      options = [
        "format"
        "--no-cache"
      ];
      includes = [ "*.py" ];
      priority = 2;
    };
    shfmt = {
      command = "shfmt";
      options = [
        "--write"
        "--indent=2"
      ];
      includes = [ "*.sh" ];
    };
    prettier = {
      command = "prettier";
      options = [
        "--write"
        "--log-level=warn"
      ];
      includes = [
        "*.cjs"
        "*.css"
        "*.js"
        "*.jsx"
        "*.mjs"
      ];
    };
    qmlformat = {
      command = "qmlformat";
      options = [ "--inplace" ];
      includes = [ "*.qml" ];
    };
    stylua = {
      command = "stylua";
      includes = [ "*.lua" ];
    };
  };
}
