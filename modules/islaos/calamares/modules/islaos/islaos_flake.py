# The machine's flake (the account password is set by the users module after the install) and choices for the islaOS install job (mirrors modules/islaos/install.sh).
import os
import re
import shutil
import subprocess

PATH = "@path@"
FLAKE_SRC = "/etc/islaos/flake"

# What graphics.qml sets, and the summary shows.
NVIDIA_CHOICE = "NVIDIA driver"

FLAKE_NIX = """{
  inputs.islaos.url = "path:/mnt/etc/islaos/flake";
  outputs = { islaos, ... }: {
    nixosConfigurations.islaos = islaos.nixosConfigurations.islaos.extendModules {
      modules = [ ./hardware-configuration.nix ./local.nix ];
    };
  };
}
"""

LOCAL_NIX = """{{
  networking.hostName = "{host}";
  islaos.user = "{user}";
  users.users."{user}".description = "{name}";
  time.timeZone = "{tz}";
  i18n.defaultLocale = "{locale}";
  services.xserver.xkb.layout = "{layout}";
  services.xserver.xkb.variant = "{variant}";
{bios}{nvidia}}}
"""

def choose(value, pattern, default):
    """A user choice, or the default when it is missing or not shaped like one."""
    return value if isinstance(value, str) and re.fullmatch(pattern, value) else default


def full_name(value):
    """The name typed in the installer, safe inside a Nix string and in /etc/passwd."""
    name = "".join(c for c in value if c.isprintable() and c not in ':,') if isinstance(value, str) else ""
    return re.sub(r'(["\\]|\$(?={))', r"\\\1", name.strip())


def machine_choices(gs):
    """Host, user and full name, time zone, language and keyboard, validated like install.sh."""
    zone = "{}/{}".format(gs.value("locationRegion") or "", gs.value("locationZone") or "")
    lang = (gs.value("localeConf") or {}).get("LANG", "")
    return {
        "host": choose(gs.value("hostname"), r"[A-Za-z0-9][A-Za-z0-9-]{0,62}", "islaos"),
        "user": choose(gs.value("username"), r"[a-z][a-z0-9_-]*", "isla"),
        "name": full_name(gs.value("fullname")),
        "tz": choose(zone, r"[A-Za-z0-9_+-]+(/[A-Za-z0-9_+-]+)*", "UTC"),
        "locale": choose(lang.split("/")[0], r"[a-z]{2,3}_[A-Z]{2}\.UTF-8", "en_US.UTF-8"),
        "layout": choose(gs.value("keyboardLayout"), r"[a-z]{2,8}", "us"),
        "variant": choose(gs.value("keyboardVariant"), r"[a-z0-9_-]{1,32}", ""),
    }


def nvidia_line(gs):
    """The local.nix line that installs NVIDIA's driver, empty unless the Graphics page chose it."""
    chosen = gs.value("packagechooser_graphics") == NVIDIA_CHOICE
    return "  islaos.nvidia.enable = true;\n" if chosen else ""


def run_tool(cmd, cwd=None):
    env = dict(os.environ, PATH=PATH, HOME="/root")
    return subprocess.run(cmd, cwd=cwd, env=env, capture_output=True, text=True)


def write_flake(root, choices):
    """The installed system's flake: the template plus this machine's choices."""
    etc = os.path.join(root, "etc/nixos")
    copy = os.path.join(root, "etc/islaos/flake")
    os.makedirs(etc, exist_ok=True)
    # Keep symlinks as links: the source has some that point up the tree, which a copy would follow forever.
    shutil.copytree(os.path.realpath(FLAKE_SRC), copy, symlinks=True, dirs_exist_ok=True)
    for dirpath, _, files in os.walk(copy):
        os.chmod(dirpath, 0o755)
        for name in files:
            path = os.path.join(dirpath, name)
            if not os.path.islink(path):
                os.chmod(path, 0o644)
    with open(os.path.join(etc, "flake.nix"), "w") as f:
        f.write(FLAKE_NIX.replace("/mnt", root))
    with open(os.path.join(etc, "local.nix"), "w") as f:
        f.write(LOCAL_NIX.format(**choices))
    return etc


def lock_flake(etc):
    """Flakes read tracked files only, and a path input needs a lock."""
    steps = [["git", "init", "-q"], ["git", "add", "."], ["nix", "flake", "lock"]]
    for step in steps:
        done = run_tool(step, cwd=etc)
        if done.returncode != 0:
            return done.stderr[-600:]
    return None


