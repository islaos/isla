//! isla-system: the system helper of the Isla island shell. The BlueZ
//! pairing agent (bluetoothd's questions become `request` events, the
//! island's answers go back), the polkit authentication agent (polkitd's
//! requests become a dialog, the password goes to polkit's helper),
//! logind's session actions, the session's lock (`locked` events), power
//! profile holds, GameMode's clients, the apps holding a camera open
//! (`camera` events), the System glance's sampler (`sample` events while
//! watched), Tailscale through tailscaled's LocalAPI (`tailscale` events
//! while watched), the Wallhaven browser (searches, thumbnails and
//! downloads through curl, the API key in the keyring), Wallpaper Engine's
//! Steam Workshop (searches and previews through curl with the user's Steam
//! Web API key, the items Steam downloaded), Settings > Games (MangoHud's
//! config files, the Steam games installed and running), the NixOS switch
//! listener (`switch` events) and the Sound page's cards (pw-dump parsed
//! here, `audioCards`). JSON requests on stdin, one per line,
//! replies and events on stdout (PROTOCOL.md). Each area is a module with
//! its own `handle`.
//!
//! `ISLA_BT_DEFAULT_AGENT=1` registers the agent as BlueZ's default;
//! `ISLA_POLKIT=1` serves the polkit agent; `ISLA_SYSTEM_FAKE=1` samples a
//! synthetic machine, `ISLA_SYSTEM_GPU=0` hides the GPU;
//! `ISLA_TAILSCALE_SOCKET` and `ISLA_SWITCH_SOCKET` move the two sockets;
//! `ISLA_SYSTEM_VIDEO_DIR` is where the camera nodes are (`/dev`);
//! `ISLA_PW_DUMP` stands in for pw-dump.
//!
//! Inside an isla-sandbox (`ISLA_SANDBOX_OWNED`), the system bus is used
//! only when `DBUS_SYSTEM_BUS_ADDRESS` is the sandbox's own: otherwise no
//! area connects, and session actions, power holds, BlueZ and polkit answer
//! `offline`, so a sandbox never reboots, pairs or authenticates on the
//! real machine. Tailscale is fenced the same way (only a socket inside the
//! sandbox), and so is Wallhaven: inside a sandbox only the fake site on an
//! `ISLA_WALLHAVEN_SOCKET` under it (else `offline`, never wallhaven.cc),
//! and so is the Workshop (`ISLA_STEAM_SOCKET`, and `ISLA_STEAM_ROOT` for
//! the library, never the machine's Steam), and `ISLA_SECRET_TOOL` (a fake
//! keyring) is honoured only there. Games writes only under a config home
//! inside the sandbox and reads running games only from its
//! `ISLA_GAMES_RUNNING` fixture, never the machine's processes. The
//! sampler and the switch listener need no bus and run anywhere. The camera
//! watch, inside a sandbox, looks only under its directory.

mod audio;
mod bluez;
mod camera;
mod gamemode;
mod games;
mod locked;
mod login;
mod polkit;
mod power;
mod proto;
mod sampler;
mod sandbox;
mod sleep;
mod switch;
mod tailscale;
mod wallhaven;
mod web;
mod workshop;

use std::io::BufRead;

use proto::Req;
use zbus::blocking::Connection;
use zeroize::Zeroize;

struct Areas {
    /// The System glance's sampler: no bus, so present everywhere.
    sampler: sampler::Sampler,
    /// Tailscale's LocalAPI: no bus, fenced by its socket's path.
    tailscale: tailscale::Tailscale,
    /// The camera holders: no bus, fenced by its directory.
    camera: camera::Camera,
    /// Wallhaven through curl: no bus, fenced by its fake socket.
    wallhaven: wallhaven::Wallhaven,
    /// The Workshop through curl and the Steam root: fenced like Wallhaven.
    workshop: workshop::Workshop,
    /// Settings > Games: MangoHud's files, the Steam games installed and
    /// running; fenced by the config home, the Steam root and a fixture.
    games: games::Games,
    bluez: Option<bluez::Bluez>,
    polkit: Option<polkit::Polkit>,
    /// The system connection of the session actions and the power holds,
    /// kept for the whole process: the holds live as long as it does.
    system: Option<Connection>,
    power: Option<power::Power>,
}

fn main() {
    proto::event("ready", serde_json::json!({ "version": env!("CARGO_PKG_VERSION") }));
    let default_agent = std::env::var("ISLA_BT_DEFAULT_AGENT").is_ok_and(|v| v == "1");
    let mut areas = Areas {
        sampler: sampler::start(),
        tailscale: tailscale::start(),
        camera: camera::start(),
        wallhaven: wallhaven::start(),
        workshop: workshop::start(),
        games: games::start(),
        bluez: None,
        polkit: None,
        power: None,
        system: None,
    };
    // The switch listener is the whole process's, bus or not.
    let switch = switch::start();
    if sandbox::system_allowed() {
        let system = Connection::system().map_err(|error| eprintln!("isla-system: system bus: {error}")).ok();
        if let Some(conn) = &system {
            sleep::start(conn);
            locked::start(conn);
        }
        areas.bluez = bluez::start(default_agent);
        areas.polkit = if polkit::wanted() { polkit::start() } else { None };
        areas.power = system.as_ref().map(power::start);
        areas.system = system;
    } else {
        eprintln!("isla-system: in a sandbox without its own system bus: no system actions");
    }
    gamemode::start();
    for line in std::io::stdin().lock().lines() {
        let Ok(mut line) = line else { break };
        if !line.trim().is_empty() {
            match Req::parse(&line) {
                Ok(req) => dispatch(&areas, req),
                Err(error) => eprintln!("isla-system: {error:#}"),
            }
        }
        // A polkit answer carries a password: no line outlives its request.
        line.zeroize();
    }
    // stdin closed: the island is gone, and nothing may stay accepted.
    // The power holds go with the process; the switch socket is removed.
    if let Some(bluez) = &areas.bluez {
        bluez.close();
    }
    if let Some(polkit) = &areas.polkit {
        polkit.close();
    }
    if let Some(switch) = &switch {
        switch.close();
    }
    std::process::exit(0);
}

fn dispatch(areas: &Areas, mut req: Req) {
    let Err(rest) = areas.sampler.handle(req) else { return };
    req = rest;
    let Err(rest) = audio::handle(req) else { return };
    req = rest;
    let Err(rest) = areas.tailscale.handle(req) else { return };
    req = rest;
    let Err(rest) = areas.camera.handle(req) else { return };
    req = rest;
    let Err(rest) = areas.wallhaven.handle(req) else { return };
    req = rest;
    let Err(rest) = areas.workshop.handle(req) else { return };
    req = rest;
    let Err(rest) = areas.games.handle(req) else { return };
    req = rest;
    if let Some(bluez) = &areas.bluez {
        let Err(rest) = bluez.handle(req) else { return };
        req = rest;
    }
    if let Some(polkit) = &areas.polkit {
        let Err(rest) = polkit.handle(req) else { return };
        req = rest;
    }
    if let Some(conn) = &areas.system {
        let Err(rest) = login::handle(conn, req) else { return };
        req = rest;
    }
    if let Some(power) = &areas.power {
        let Err(rest) = power.handle(req) else { return };
        req = rest;
    }
    match req.cmd.as_str() {
        "answer" | "pair" | "cancelPair" | "agent" | "session" | "hold" | "release" | "polkitAnswer"
        | "polkitIdentity" | "polkitCancel" | "polkitResolve" => {
            req.fail("offline", "no system bus or no polkit agent")
        }
        _ => {
            let message = format!("unknown command {}", req.cmd);
            req.fail("unknown", &message);
        }
    }
}
