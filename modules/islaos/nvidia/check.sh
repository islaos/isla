# islaos-nvidia-check: exit 0 when the card that drives the screens is an NVIDIA one the driver supports with its open kernel module (Turing, device id 0x1e00, or newer).
# shellcheck shell=bash
# ISLAOS_PCI_DEVICES is another device folder, for tests.
for dev in "${ISLAOS_PCI_DEVICES:-/sys/bus/pci/devices}"/*; do
  # A laptop whose built-in graphics drive the screen has boot_vga 0 here: Mesa runs it.
  [ "$(cat "$dev/boot_vga" 2>/dev/null)" = 1 ] || continue
  [ "$(cat "$dev/vendor")" = 0x10de ] || continue
  id=$(cat "$dev/device")
  if ((id >= 0x1e00)); then
    exit 0
  fi
done
exit 1
