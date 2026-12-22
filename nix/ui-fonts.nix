# The fonts.conf of the UI checks. makeFontsConf alone reads the machine's and the user's fonts and settings, so a runner would render unlike the desktop that shot the goldens (Ubuntu turns subpixel RGB on).
stable:
let
  conf = stable.makeFontsConf {
    fontDirectories = [
      stable.dejavu_fonts
      stable.gyre-fonts
      stable.nerd-fonts.jetbrains-mono
      stable.noto-fonts
      stable.noto-fonts-color-emoji
    ];
  };
  # The generic families the Storybook goldens were shot with; they must come before fontconfig's own lists.
  prefer =
    generic: family:
    "<alias><family>${generic}</family><prefer><family>${family}</family></prefer></alias>";
  defaults =
    prefer "sans-serif" "DejaVu Sans"
    + prefer "serif" "DejaVu Serif"
    + prefer "monospace" "DejaVu Sans Mono";
  # fontconfig's own rules, minus the two that load /etc/fonts/local.conf and the user's configuration.
  rules = stable.runCommand "isla-ci-fonts-conf.d" { } ''
    cp -rL --no-preserve=mode ${stable.fontconfig.out}/etc/fonts/conf.d $out
    rm $out/50-user.conf $out/51-local.conf
  '';
in
stable.runCommand "isla-ci-fonts.conf" { } ''
  grep -q '>/etc/fonts/conf.d<' ${conf}
  sed -e 's|<include [^>]*>/etc/fonts/conf.d<|${defaults}<include>${rules}<|' \
    -e '\|<dir>/usr/|d' -e '\|<dir>~/|d' -e '\|<dir>/nix/var/|d' -e '\|<dir prefix="xdg">|d' ${conf} >$out
''
