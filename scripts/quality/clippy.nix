# Clippy over a buildRustPackage crate, offline on its vendored Cargo.lock
# deps: the output is cargo's JSON messages, which the checker ratchets.
# `confDir` holds the crate's clippy.toml (too-many-lines-threshold).
{
  clippy,
  package,
  confDir,
}:
package.overrideAttrs (old: {
  pname = "${old.pname}-clippy";
  nativeBuildInputs = old.nativeBuildInputs ++ [ clippy ];
  CLIPPY_CONF_DIR = confDir;
  buildPhase = ''
    runHook preBuild
    cargo clippy --offline --all-targets --message-format=json \
      -- -W clippy::too_many_lines > clippy.json
    runHook postBuild
  '';
  doCheck = false;
  installPhase = ''
    cp clippy.json $out
  '';
  postInstall = "";
  dontFixup = true;
})
