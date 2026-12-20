# islaos-install DISK [--user NAME] [--host NAME]: wipe DISK (UEFI, GPT: a 512 MiB ESP and ext4 root), write /etc/nixos/flake.nix and run nixos-install. Run it as root.
# shellcheck shell=bash
disk=${1:-}
user=isla host=islaos
[ "$#" -gt 0 ] && shift
while [ "$#" -gt 0 ]; do
  case "$1" in
    --user) user=${2:?--user needs a name}; shift 2 ;;
    --host) host=${2:?--host needs a name}; shift 2 ;;
    *) echo "unknown option $1" >&2; exit 2 ;;
  esac
done

if [ -z "$disk" ] || [ ! -b "$disk" ]; then
  echo "usage: islaos-install /dev/DISK [--user NAME] [--host NAME]" >&2
  lsblk -d -o NAME,SIZE,MODEL,TRAN
  exit 2
fi
[ "$(id -u)" -eq 0 ] || { echo "run it as root: sudo islaos-install $disk" >&2; exit 1; }
[ -d /sys/firmware/efi ] || { echo "islaOS installs on UEFI machines only" >&2; exit 1; }
[[ $user =~ ^[a-z][a-z0-9_-]*$ ]] || { echo "bad user name: $user" >&2; exit 2; }

lsblk -o NAME,SIZE,FSTYPE,LABEL,MOUNTPOINTS "$disk"
echo
echo "This ERASES $disk and installs islaOS for user '$user' on host '$host'."
read -r -p "Type the disk path again to continue: " again
[ "$again" = "$disk" ] || { echo "not confirmed, nothing changed" >&2; exit 1; }
read -r -s -p "Password for $user: " pass; echo
read -r -s -p "Again: " pass2; echo
[ -n "$pass" ] && [ "$pass" = "$pass2" ] || { echo "passwords differ or are empty" >&2; exit 1; }
hash=$(mkpasswd -m sha-512 "$pass")

# nvme0n1p1 and sda1 name their partitions differently.
part() { case "$disk" in *[0-9]) echo "${disk}p$1" ;; *) echo "${disk}$1" ;; esac; }

umount -R /mnt 2>/dev/null || true
parted -s "$disk" -- mklabel gpt \
  mkpart ESP fat32 1MiB 513MiB set 1 esp on \
  mkpart root ext4 513MiB 100%
udevadm settle
mkfs.fat -F 32 -n ESP "$(part 1)"
mkfs.ext4 -F -L islaos "$(part 2)"
udevadm settle
mount "$(part 2)" /mnt
mkdir -p /mnt/boot
mount "$(part 1)" /mnt/boot

# The installed system's flake: the template plus this machine's choices. It
# points at the flake on this image, copied to the new disk so the system
# can rebuild itself (`sudo nixos-rebuild switch --flake /etc/nixos#islaos`).
mkdir -p /mnt/etc/nixos /mnt/etc/islaos/flake
cp -r --no-preserve=mode,ownership "$(readlink -f /etc/islaos/flake)/." /mnt/etc/islaos/flake
cat >/mnt/etc/nixos/flake.nix <<EOF
{
  inputs.islaos.url = "path:/mnt/etc/islaos/flake";
  outputs = { islaos, ... }: {
    nixosConfigurations.islaos = islaos.nixosConfigurations.islaos.extendModules {
      modules = [ ./local.nix ];
    };
  };
}
EOF
cat >/mnt/etc/nixos/local.nix <<EOF
{
  networking.hostName = "$host";
  islaos.user = "$user";
  users.users.$user.hashedPassword = "$hash";
}
EOF
# Flakes read tracked files only, and a path input needs a lock. The input is
# read at its /mnt location here (a symlinked /etc/islaos cannot be a path
# input) and rewritten to the path it has once the disk is the root.
(cd /mnt/etc/nixos && git init -q && git add . && nix flake lock)
nixos-install --no-root-passwd --flake "path:/mnt/etc/nixos#islaos"
sed -i 's#/mnt/etc/#/etc/#' /mnt/etc/nixos/flake.nix /mnt/etc/nixos/flake.lock
echo "Installed. Remove the install medium and reboot."
