# isla-launch: how the island opens an app, focusing its window when it has one. hyprctl and systemd-run are the session's.
{
  writeShellApplication,
  coreutils,
  findutils,
  gawk,
  jq,
  util-linux,
}:
writeShellApplication {
  name = "isla-launch";
  runtimeInputs = [
    coreutils
    findutils
    gawk
    jq
    util-linux
  ];
  text = builtins.readFile ./launch.sh;
}
