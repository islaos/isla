# islaOS' Calamares config: settings and module confs, the `islaos` install job and the branding.
{
  lib,
  stdenv,
  glibcLocales,
  nixos-install-tools,
  nix,
  git,
  coreutils,
  util-linux,
  gnused,
  calamares,
}:
stdenv.mkDerivation {
  pname = "islaos-calamares";
  version = "1";
  src = ./.;
  dontBuild = true;

  installPhase = ''
    runHook preInstall
    mkdir -p $out/{etc,lib,share}/calamares
    cp config/settings.conf $out/etc/calamares/settings.conf
    cp -r config/modules $out/etc/calamares/modules
    cp -r modules $out/lib/calamares/modules
    cp -r branding $out/share/calamares/branding
    # `calamares -c DIR` reads everything from DIR: the branding and Calamares' own QML pages.
    ln -s $out/share/calamares/branding $out/etc/calamares/branding
    ln -s ${calamares}/share/calamares/qml $out/etc/calamares/qml

    substituteInPlace $out/etc/calamares/settings.conf --replace-fail @out@ $out
    substituteInPlace $out/share/calamares/branding/islaos/stylesheet.qss --replace-fail @out@ $out/etc/calamares
    substituteInPlace $out/etc/calamares/modules/locale.conf --replace-fail @glibcLocales@ ${glibcLocales}
    for f in main.py islaos_flake.py; do
      substituteInPlace $out/lib/calamares/modules/islaos/$f \
        --replace-quiet @path@ ${
          lib.makeBinPath [
            nixos-install-tools
            nix
            git
            coreutils
            util-linux
            gnused
          ]
        } \
        --replace-quiet @nixosGenerateConfig@ ${nixos-install-tools}/bin/nixos-generate-config \
        --replace-quiet @nixosInstall@ ${nixos-install-tools}/bin/nixos-install
    done
    runHook postInstall
  '';

  meta.description = "islaOS' Calamares configuration, install job and branding";
}
