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
//! listener (`switch` events), Logitech mice and headsets (`peripherals`
//! events) and the Sound page's cards (pw-dump parsed
//! here, `audioCards`), each monitor's own controls over DDC/CI
//! (`monitorRead`, `monitorSet`). JSON requests on stdin, one per line,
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
//! real machine; monitors there are fake ones, no i2c device opened. Tailscale is fenced the same way (only a socket inside the
//! sandbox), and so is Wallhaven: inside a sandbox only the fake site on an
//! `ISLA_WALLHAVEN_SOCKET` under it (else `offline`, never wallhaven.cc),
//! and so is the Workshop (`ISLA_STEAM_SOCKET`, and `ISLA_STEAM_ROOT` for
//! the library, never the machine's Steam), and `ISLA_SECRET_TOOL` (a fake
//! keyring) is honoured only there. Games writes only under a config home
//! inside the sandbox and reads running games only from its
//! `ISLA_GAMES_RUNNING` fixture, never the machine's processes. The
//! sampler and the switch listener need no bus and run anywhere. The camera
//! watch, inside a sandbox, looks only under its directory. Peripherals
//! there are fakes: no hidraw node is opened.

mod areas;
mod audio;
mod bluez;
mod camera;
mod gamemode;
mod games;
mod locked;
mod login;
mod monitors;
mod peripherals;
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

use areas::{Areas, dispatch};
use proto::Req;
use zbus::blocking::Connection;
use zeroize::Zeroize;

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
        peripherals: peripherals::start(),
        bluez: None,
        polkit: None,
        power: None,
        system: None,
    };
    // The switch listener is the whole process's, bus or not.
    let switch = switch::start();
    connect_system(&mut areas, default_agent);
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

/// The areas on the system bus; none inside a sandbox without its own.
fn connect_system(areas: &mut Areas, default_agent: bool) {
    if !sandbox::system_allowed() {
        eprintln!("isla-system: in a sandbox without its own system bus: no system actions");
        return;
    }
    let system = Connection::system().map_err(|error| eprintln!("isla-system: system bus: {error}")).ok();
    if let Some(conn) = &system {
        sleep::start(conn);
        locked::start(conn);
    }
    areas.bluez = bluez::start(default_agent);
    areas.polkit = if polkit::wanted() { polkit::start() } else { None };
    areas.power = system.as_ref().map(power::start);
    areas.system = system;
}
