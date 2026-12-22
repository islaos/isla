# Line coverage of every suite, one lcov file per component: building `coverage-data` runs the tests, checks.coverage compares it with tools/coverage/floors.json.
{ self, lib }:
system: pkgs:
let
  llvm = pkgs.rustc.llvmPackages.llvm;
  # The crate built as usual, its tests run under cargo-llvm-cov instead.
  rust =
    name:
    self.packages.${system}.${name}.overrideAttrs (old: {
      pname = "${name}-coverage";
      nativeBuildInputs = old.nativeBuildInputs ++ [ pkgs.cargo-llvm-cov ];
      LLVM_COV = "${llvm}/bin/llvm-cov";
      LLVM_PROFDATA = "${llvm}/bin/llvm-profdata";
      buildPhase = "true";
      checkPhase = ''
        cargo llvm-cov --offline -j "$NIX_BUILD_CORES" --lcov --output-path lines.info
      '';
      doCheck = true;
      installPhase = "cp lines.info $out";
      dontFixup = true;
    });
  python = pkgs.python3.withPackages (ps: [
    ps.coverage
    ps.lizard
  ]);
  # `dirs` are copied from the checkout; `script` writes $out as lcov.
  suite =
    name: inputs: dirs: script:
    pkgs.runCommand "isla-coverage-${name}" { nativeBuildInputs = inputs; } ''
      ${lib.concatMapStrings (dir: ''
        mkdir -p "$(dirname ${dir})"
        cp -r ${../. + "/${dir}"} ${dir}
      '') dirs}
      chmod -R u+w .
      export HOME=$TMPDIR
      ${script}
    '';
  # Node reports only the files the tests load: `sources` (a find
  # expression) names every source file, and the rest count as unrun.
  node =
    name: dirs: sources: tests:
    suite name [ pkgs.nodejs-slim pkgs.python3 ] dirs ''
      node --test --experimental-test-coverage --test-reporter=lcov \
        --test-reporter-destination=lines.info ${tests}
      find ${sources} | sort |
        python3 ${../tools/coverage/unloaded.py} lines.info >$out
    '';
  components = {
    isla-calendar = rust "isla-calendar";
    isla-files = rust "isla-files";
    isla-idle = rust "isla-idle";
    isla-mail = rust "isla-mail";
    isla-system = rust "isla-system";
    quality =
      suite "quality"
        [
          python
          pkgs.tokei
          pkgs.git
        ]
        [ "scripts/quality" ]
        ''
          cd scripts/quality
          printf '[run]\npatch = subprocess\nparallel = true\nsource = .\nomit = tests/*\n' >.coveragerc
          export COVERAGE_RCFILE=$PWD/.coveragerc
          coverage run -m unittest discover -s tests -t .
          coverage combine
          coverage lcov -o $out
        '';
    spotify-auth = suite "spotify-auth" [ python ] [ "shell/apps/spotify" ] ''
      cd shell/apps/spotify
      printf '[run]\npatch = subprocess\nparallel = true\nsource = setup\n' >.coveragerc
      export COVERAGE_RCFILE=$PWD/.coveragerc
      for t in dev/test_auth*.py; do coverage run "$t"; done
      coverage combine
      coverage lcov -o $out
    '';
    ci-tools = suite "ci-tools" [ python pkgs.git ] [ "tools/ci" "tools/coverage" ] ''
      for dir in tools/ci tools/coverage; do
        (cd "$dir" && coverage run --data-file="$TMPDIR/.coverage.''${dir##*/}" --source=. --omit='test_*' -m unittest)
      done
      coverage combine "$TMPDIR"
      coverage lcov -o $out
    '';
    ui-tools = node "ui-tools" [
      "tools/ui"
    ] "tools/ui -name '*.mjs' ! -path '*/tests/*'" "tools/ui/tests/*.test.mjs";
    features-guide = node "features-guide" [
      "shell"
      "modules"
      "tools/guide"
    ] "tools/guide -name '*.mjs' ! -name '*-test.mjs'" "tools/guide/drift-test.mjs";
  };
  data = pkgs.linkFarm "isla-coverage-data" (
    lib.mapAttrsToList (name: path: {
      name = "${name}.info";
      inherit path;
    }) components
  );
in
{
  packages.coverage-data = data;
  checks.coverage = pkgs.runCommand "isla-coverage-floor" { nativeBuildInputs = [ pkgs.python3 ]; } ''
    python3 ${../tools/coverage/floor.py} --data ${data} --floors ${../tools/coverage/floors.json} | tee $out
  '';
}
