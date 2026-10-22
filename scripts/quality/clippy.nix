# Clippy over a buildRustPackage crate, offline on its vendored deps, emitting cargo's JSON messages.
#
# The checker ratchets those messages. `confDir` holds the crate's clippy.toml
# (too-many-lines-threshold).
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
    cargo clippy --offline --message-format=json \
      -- -W clippy::too_many_lines > clippy.json
    runHook postBuild
  '';
  doCheck = false;
  installPhase = ''
    cp clippy.json "$out"
  '';
  postInstall = "";
  dontFixup = true;
})
