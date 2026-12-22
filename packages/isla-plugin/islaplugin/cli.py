# isla-plugin's command line.
import argparse
import subprocess
import sys

from . import commands
from .tools.printable import printable

# name: (function, help, arguments)
COMMANDS = {
    "list": (commands.listing, "the installed plugins", ["--json"]),
    "install": (commands.add, "install a folder or a git URL, disabled", ["source"]),
    "enable": (commands.enable, "turn a plugin on", ["id"]),
    "disable": (commands.disable, "turn a plugin off", ["id"]),
    "remove": (commands.remove, "delete a plugin of the user folder", ["id"]),
    "set": (commands.set_value, "change a plugin's setting", ["id", "key", "value"]),
    "rescan": (commands.rescan, "tell the shell plugins changed on disk", []),
    "new": (commands.new, "scaffold a plugin", ["id", "parent?"]),
    "check": (commands.lint, "validate a plugin folder", ["path"]),
    "helper": (commands.helper, "run a helper under limits (the shell's)", ["folder", "argv..."]),
}


def _argument(parser, name):
    if name.startswith("--"):
        parser.add_argument(name, action="store_true")
    elif name.endswith("..."):
        parser.add_argument(name[:-3], nargs=argparse.REMAINDER)
    elif name.endswith("?"):
        parser.add_argument(name[:-1], nargs="?", default=".")
    else:
        parser.add_argument(name)


def parse(argv):
    parser = argparse.ArgumentParser(prog="isla-plugin", description="Manage Isla plugins.")
    subparsers = parser.add_subparsers(dest="command", required=True)
    for name, (run, text, arguments) in COMMANDS.items():
        sub = subparsers.add_parser(name, help=text)
        sub.set_defaults(run=run)
        for argument in arguments:
            _argument(sub, argument)
    return parser.parse_args(argv)


def main(argv=None):
    args = parse(sys.argv[1:] if argv is None else argv)
    try:
        return args.run(args)
    except (ValueError, OSError, subprocess.CalledProcessError) as error:
        print(printable(f"isla-plugin: {error}"), file=sys.stderr)
        return 1
