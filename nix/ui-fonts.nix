# The fonts.conf of the UI checks. makeFontsConf alone reads the machine's /etc/fonts and font folders, so a runner would render with its own settings (Ubuntu turns subpixel RGB on) and fallbacks.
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
in
stable.runCommand "isla-ci-fonts.conf" { } ''
  grep -q '>/etc/fonts/conf.d<' ${conf}
  sed -e 's|<include [^>]*>/etc/fonts/conf.d<|${defaults}<include>${stable.fontconfig.out}/etc/fonts/conf.d<|' \
    -e '\|<dir>/usr/|d' -e '\|<dir>~/|d' -e '\|<dir>/nix/var/|d' ${conf} >$out
''
