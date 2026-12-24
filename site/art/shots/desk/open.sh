# Runs inside the sandbox: opens one terminal of invented text. usage: open.sh WORKSPACE TITLE FILE light|dark
# shellcheck shell=sh
here=$(dirname "$0")
if [ "$4" = light ]; then bg=fbfbfd fg=1b1f27; else bg=15181f fg=d8dde8; fi
hyprctl dispatch "hl.dsp.exec_cmd([[foot -T '$2' -a '$2' -o main.font=monospace:size=10 -o main.pad=12x8 -o colors-dark.background=$bg -o colors-dark.foreground=$fg sh -c 'cat $here/$3; sleep 1d']], { workspace = '$1 silent' })"
