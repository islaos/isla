# Peripherals

Logitech mice (HID++ 2.0), Centurion headsets and Keychron keyboards on `/dev/hidraw*`.

## How it works

One thread (`run.rs`) owns every node. It sleeps in `poll` on the nodes,
on `/dev` (hotplug) and on the requests, and reads batteries every five
minutes. A node holds devices; a device holds parts, one per HID++ feature,
each reading and writing its own controls. Feature indices are asked for at
run time. Other programs share the nodes, so a reply counts only with our
device, feature, function and software id.

A keyboard moves between its cable, Bluetooth and a receiver, each a node of
its own; each holds the keyboard and the snapshot lists the one awake. A
receiver is asked every 30 seconds who is connected.

A sandbox gets the fakes of `fake/`, which speak the same bytes; the tests
drive them too. The requests and events are in
[`PROTOCOL.md`](../../PROTOCOL.md), "Peripherals".

## What to avoid

- Never write a value the user did not set through Isla, and never remember
  the microphone's mute.
- Never touch pairing, firmware, reset or hidden features.

<!-- pages:start -->

## Small folders

- `device/`: A device: who it is and the parts that answer its controls.
- `fake/`: An in-memory mouse, headset and keyboard speaking the real protocols: what a sandbox shows and what the tests drive.
- `host/`: Which nodes there are: the machine's, or a sandbox's fakes.
- `hub/`: The devices of every open node, and what happens to them.
- `tests/`: The hub and the framing against the fake devices.
- `wire/`: One request and its reply on a hidraw node other programs read and write too.

## Files

- `clock.rs`: When the thread looks at the devices by itself: batteries every few minutes, and who is connected to a receiver more often.
- `control.rs`: A control as the island gets it, and whether a requested value fits it.
- `mod.rs`: Logitech mice (HID++ 2.0) and Centurion headsets, and Keychron keyboards: `peripheralsWatch`, the `peripherals` event and `peripheralSet`.
- `run.rs`: The thread that owns the devices.
- `store.rs`: What the user set through Isla, kept in `$XDG_STATE_HOME/isla/peripherals.json` and applied again when a device comes back.

<!-- pages:end -->
