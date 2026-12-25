# islaos-install DISK [--user NAME] [--host NAME]: wipe DISK (GPT and ext4 root, with a 512 MiB ESP on UEFI or a 1 MiB BIOS boot partition on legacy BIOS), ask the password, time zone, language and keyboard, write /etc/nixos/flake.nix and run nixos-install. Run it as root.
# shellcheck shell=bash
die() {
  echo "$2" >&2
  exit "$1"
}

disk=${1:-}
user=isla host=islaos
[ "$#" -gt 0 ] && shift
while [ "$#" -gt 0 ]; do
  case "$1" in
  --user)
    user=${2:?--user needs a name}
    shift 2
    ;;
  --host)
    host=${2:?--host needs a name}
    shift 2
    ;;
  *)
    die 2 "unknown option $1"
    ;;
  esac
done

if [ -z "$disk" ] || [ ! -b "$disk" ]; then
  echo "usage: islaos-install /dev/DISK [--user NAME] [--host NAME]" >&2
  lsblk -d -o NAME,SIZE,MODEL,TRAN
  exit 2
fi
[ "$(id -u)" -eq 0 ] || die 1 "run it as root: sudo islaos-install $disk"
[[ $user =~ ^[a-z][a-z0-9_-]*$ ]] || die 2 "bad user name: $user"

lsblk -o NAME,SIZE,FSTYPE,LABEL,MOUNTPOINTS "$disk"
echo
echo "This ERASES $disk and installs islaOS for user '$user' on host '$host'."
read -r -p "Type the disk path again to continue: " again
[ "$again" = "$disk" ] || die 1 "not confirmed, nothing changed"
read -r -s -p "Password for $user: " pass
echo
read -r -s -p "Again: " pass2
echo
[ -n "$pass" ] && [ "$pass" = "$pass2" ] || die 1 "passwords differ or are empty"
hash=$(mkpasswd -m sha-512 "$pass")

# Time zone, language and keyboard, each with a default on Enter.
read -r -p "Time zone (e.g. America/Sao_Paulo) [UTC]: " tz
tz=${tz:-UTC}
[[ $tz != *..* ]] && [ -f "/etc/zoneinfo/$tz" ] || die 2 "unknown time zone: $tz"
read -r -p "Language (e.g. pt_BR.UTF-8) [en_US.UTF-8]: " locale
locale=${locale:-en_US.UTF-8}
[[ $locale =~ ^[a-z]{2,3}_[A-Z]{2}\.UTF-8$ ]] || die 2 "bad locale: $locale"
read -r -p "Keyboard layout (e.g. br, us) [us]: " layout
layout=${layout:-us}
[[ $layout =~ ^[a-z]{2,8}$ ]] || die 2 "bad keyboard layout: $layout"

# NVIDIA's own driver, offered only for a card it supports.
nvidia=
if islaos-nvidia-check; then
  read -r -p "Install NVIDIA's own driver? It is not open source. [Y/n]: " answer
  [[ $answer =~ ^[Nn] ]] || nvidia="  islaos.nvidia.enable = true;"
fi

# nvme0n1p1 and sda1 name their partitions differently.
part() { case "$disk" in *[0-9]) echo "${disk}p$1" ;; *) echo "${disk}$1" ;; esac }

if [ -d /sys/firmware/efi ]; then
  bios=
  table=(mkpart ESP fat32 1MiB 513MiB set 1 esp on mkpart root ext4 513MiB 100%)
else
  bios="  islaos.biosDisk = \"$(islaos-stable-disk "$disk")\";"
  table=(mkpart bios 1MiB 2MiB set 1 bios_grub on mkpart root ext4 2MiB 100%)
fi

umount -R /mnt 2>/dev/null || true
parted -s "$disk" -- mklabel gpt "${table[@]}"
udevadm settle
[ -n "$bios" ] || mkfs.fat -F 32 -n ESP "$(part 1)"
mkfs.ext4 -F -L islaos "$(part 2)"
udevadm settle
mount "$(part 2)" /mnt
[ -n "$bios" ] || mount --mkdir "$(part 1)" /mnt/boot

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
  time.timeZone = "$tz";
  i18n.defaultLocale = "$locale";
  services.xserver.xkb.layout = "$layout";
$bios
$nvidia
}
EOF
# Flakes read tracked files only, and a path input needs a lock. The input is
# read at its /mnt location here (a symlinked /etc/islaos cannot be a path
# input) and rewritten to the path it has once the disk is the root.
(cd /mnt/etc/nixos && git init -q && git add . && nix flake lock)
nixos-install --no-root-passwd --flake "path:/mnt/etc/nixos#islaos"
sed -i 's#/mnt/etc/#/etc/#' /mnt/etc/nixos/flake.nix /mnt/etc/nixos/flake.lock
echo "Installed. Remove the install medium and reboot."
