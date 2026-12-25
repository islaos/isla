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
  python3,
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
    cp -r config/modules $out/etc/calamares/modules-bios
    cp config/bios/partition.conf $out/etc/calamares/modules-bios/partition.conf
    cp -r modules $out/lib/calamares/modules
    # The branding is a template of Isla's tokens: the dark defaults are rendered into
    # the config, and install-islaos renders the user's current colors at launch.
    mkdir -p $out/share/calamares/{branding,theme}
    cp theme/*.py $out/share/calamares/theme/
    cp -r branding/islaos $out/share/calamares/theme/islaos
    # `calamares -c DIR` reads everything from DIR: the branding and Calamares' own QML pages.
    ln -s $out/share/calamares/branding $out/etc/calamares/branding
    ln -s ${calamares}/share/calamares/qml $out/etc/calamares/qml

    substituteInPlace $out/etc/calamares/settings.conf --replace-fail @out@ $out
    # The same steps plus the Graphics page, for a machine NVIDIA's driver supports.
    sed 's/^  - keyboard$/&\n  - packagechooserq@graphics/' $out/etc/calamares/settings.conf \
      >$out/etc/calamares/settings-nvidia.conf
    grep -q packagechooserq@graphics$ $out/etc/calamares/settings-nvidia.conf
    # @out@ in the branding is the config root, where QSS url() needs an absolute path.
    ${python3}/bin/python3 -I $out/share/calamares/theme/render.py \
      $out/share/calamares/theme/islaos $out/share/calamares/branding/islaos --root $out/etc/calamares
    substituteInPlace $out/etc/calamares/modules{,-bios}/locale.conf \
      --replace-fail @glibcLocales@ ${glibcLocales}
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
        --replace-quiet @nixosInstall@ ${nixos-install-tools}/bin/nixos-install \
        --replace-quiet @moduleDir@ $out/lib/calamares/modules/islaos
    done
    runHook postInstall
  '';

  meta.description = "islaOS' Calamares configuration, install job and branding";
}
