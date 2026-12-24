# System sampler

The numbers of the System glance: CPU, memory, disks, network, GPU and top processes.

`watch` names the kinds to sample, and one thread sends `sample` events on a schedule until `unwatch`. Idle, it blocks with no timer. It reads through the `World` trait in `mod.rs`, which the real host and fake mode (`ISLA_SYSTEM_FAKE=1`) both implement.

- Requests and samples: [`PROTOCOL.md`](../../PROTOCOL.md), "System sampler"

<!-- pages:start -->

## Small folders

- `nvml/`: The NVIDIA GPU through NVML, loaded with `dlopen` (never `nvidia-smi`): device 0's name, use, temperature, memory and power.
- `procs/`: Top processes: `/proc/<pid>/stat` CPU time deltas and RSS, grouped by cleaned name, kernel threads skipped.
- `tests/`: Tests of the sampler: the parsers on fixtures copied from a real host, the delta math, process grouping, the network and disk rules, the EMA, watch parsing and scheduling, and fake mode.

## Files

- `cpu.rs`: CPU: usage from `/proc/stat` deltas, the mean `scaling_cur_freq`, and coretemp's mean core temperature smoothed by host config's EMA.
- `disks.rs`: Disks: the real mounts of `/proc/self/mountinfo` (filtered, one per device), their use from `statvfs`, `/` first then the largest.
- `fake.rs`: Fake mode (`ISLA_SYSTEM_FAKE=1`): a synthetic machine whose numbers move on a deterministic wave each sample; nothing of the host is read.
- `host.rs`: The real world: the host's `/proc` and `/sys` files, opened at first use and kept, read only for the kinds a sample asks for.
- `kinds.rs`: The kinds a watch asks for, and parsing a `watch` request.
- `memory.rs`: Memory from `/proc/meminfo`, and load from `/proc/loadavg` and `/proc/uptime`.
- `mod.rs`: The System glance's sampler: `watch` and `unwatch` go to one thread that samples the watched kinds on a deadline schedule and sends `sample` events; idle, it blocks on its channel with no timer at all.
- `network.rs`: Network: `/proc/net/dev` rates summed over the real interfaces (no loopback, bridges, veth, tun or tap), with the busiest one named.
- `sysfs.rs`: Files kept open and re-read in place (`/proc` and `/sys` values), and the hwmon lookup by name.
- `worker.rs`: The sampler thread's state: the watch in force, its schedule and the `World` it samples.

<!-- pages:end -->
