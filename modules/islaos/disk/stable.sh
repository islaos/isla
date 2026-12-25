# islaos-stable-disk DISK: the disk's by-id name, which stays put when disks are reordered, or DISK itself.
# shellcheck shell=bash
for id in /dev/disk/by-id/*; do
  if [ "$(readlink -f "$id")" = "$(readlink -f "$1")" ]; then echo "$id" && exit; fi
done
echo "$1"
