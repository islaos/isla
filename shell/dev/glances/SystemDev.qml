// Dev IPC for the System glance: invented numbers in place of this machine's (isladevsystem), so its goldens hold still.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services.sampler

Scope {
    id: dev

    IpcHandler {
        target: "isladevsystem"

        function fake(): string {
            const gib = 1024 * 1024 * 1024;
            const s = Sampler;
            s.fake = true;
            s.gpu = false;
            for (const kind of ["cpu", "memory", "disks", "network", "gpu", "sensors", "load", "processes"])
                s.forget(kind);
            const sample = {
                cpu: {
                    usage: 18,
                    mhz: 3600,
                    temp: 48
                },
                memory: {
                    used: 12 * gib,
                    total: 32 * gib,
                    swapUsed: 0,
                    swapTotal: 8 * gib
                },
                disks: [
                    {
                        mount: "/",
                        used: 180 * gib,
                        total: 500 * gib
                    },
                    {
                        mount: "/data",
                        used: 64 * gib,
                        total: 100 * gib
                    }
                ],
                network: {
                    iface: "eth0",
                    rx: 1500000,
                    tx: 120000,
                    hidden: 0
                },
                sensors: {
                    nvme: 39
                },
                load: {
                    one: 1.2,
                    uptime: 3 * 86400 + 4 * 3600
                },
                processes: [["editor", 6.4, 900], ["browser", 4.1, 1600], ["terminal", 0.8, 120], ["music", 0.3, 240]].map(p => ({
                            name: p[0],
                            cpu: p[1],
                            memory: p[2] * 1024 * 1024
                        }))
            };
            // A full history, so the graphs are flat lines from edge to edge.
            for (let i = 0; i < 40; i++)
                s.take(sample);
            return "ok";
        }
        function clear(): string {
            Sampler.fake = false;
            return "ok";
        }
    }
}
