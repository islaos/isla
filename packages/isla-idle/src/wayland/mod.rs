//! The compositor side: ext-idle-notify-v1 for Lock after and Turn off
//! monitors after, and wlr-output-power-management for turning monitors
//! off and on (no hyprctl). With Apps can keep the screen awake on, the
//! compositor's own idle inhibitors (idle-inhibit-unstable-v1) hold the
//! notifications back, so Wayland clients inhibit with no code here; off,
//! input-only notifications (ext-idle-notify v2) ignore them.

use std::sync::mpsc::Sender;
use std::sync::{Arc, Mutex};

use wayland_client::globals::{GlobalList, registry_queue_init};
use wayland_client::protocol::{wl_output::WlOutput, wl_registry, wl_seat::WlSeat};
use wayland_client::{Connection, Proxy, QueueHandle};
use wayland_protocols::ext::idle_notify::v1::client::ext_idle_notifier_v1::ExtIdleNotifierV1;
use wayland_protocols_wlr::output_power_management::v1::client::zwlr_output_power_manager_v1::ZwlrOutputPowerManagerV1;
use wayland_protocols_wlr::output_power_management::v1::client::zwlr_output_power_v1::{
    Mode, ZwlrOutputPowerV1,
};

mod dispatch;

use crate::config::Settings;
use crate::machine::{Event, Listener};

pub(crate) type Outputs = Arc<Mutex<Vec<(u32, ZwlrOutputPowerV1)>>>;

/// Turns the monitors on or off from any thread.
pub struct Monitors {
    conn: Connection,
    outputs: Outputs,
}

impl Monitors {
    pub fn set(&self, on: bool) {
        let mode = if on { Mode::On } else { Mode::Off };
        for (_, power) in self.outputs.lock().unwrap_or_else(|e| e.into_inner()).iter() {
            power.set_mode(mode);
        }
        let _ = self.conn.flush();
    }
}

pub(crate) struct App {
    pub(crate) tx: Sender<Event>,
    manager: Option<ZwlrOutputPowerManagerV1>,
    pub(crate) outputs: Outputs,
}

impl App {
    pub(crate) fn add_output(
        &self,
        registry: &wl_registry::WlRegistry,
        name: u32,
        version: u32,
        qh: &QueueHandle<App>,
    ) {
        let Some(manager) = &self.manager else { return };
        let output: WlOutput = registry.bind(name, version.min(4), qh, ());
        let power = manager.get_output_power(&output, qh, ());
        self.outputs.lock().unwrap_or_else(|e| e.into_inner()).push((name, power));
    }
}

fn notify(globals: &GlobalList, cfg: &Settings, qh: &QueueHandle<App>) -> Result<(), String> {
    let notifier: ExtIdleNotifierV1 =
        globals.bind(qh, 1..=2, ()).map_err(|e| format!("ext-idle-notify-v1: {e}"))?;
    let seat: WlSeat = globals.bind(qh, 1..=1, ()).map_err(|e| format!("wl_seat: {e}"))?;
    let input_only = !cfg.apps_keep_awake && notifier.version() >= 2;
    for (listener, seconds) in
        [(Listener::Lock, cfg.lock_after), (Listener::Monitors, cfg.monitors_off_after)]
    {
        let ms = seconds.saturating_mul(1000);
        match seconds {
            0 => {}
            _ if input_only => drop(notifier.get_input_idle_notification(ms, &seat, qh, listener)),
            _ => drop(notifier.get_idle_notification(ms, &seat, qh, listener)),
        }
    }
    Ok(())
}

/// Connects, arms the notifications and dispatches on a thread of its own.
/// A lost compositor ends the process: systemd restarts the unit.
pub fn start(cfg: &Settings, tx: Sender<Event>) -> Result<Monitors, String> {
    let conn = Connection::connect_to_env().map_err(|e| format!("connecting to Wayland: {e}"))?;
    let (globals, mut queue) = registry_queue_init::<App>(&conn).map_err(|e| e.to_string())?;
    let qh = queue.handle();
    let outputs = Outputs::default();
    let manager: Option<ZwlrOutputPowerManagerV1> = globals.bind(&qh, 1..=1, ()).ok();
    if manager.is_none() {
        eprintln!("isla-idle: no wlr-output-power-management: monitors stay on");
    }
    let mut app = App { tx, manager, outputs: outputs.clone() };
    let registry = globals.registry();
    for global in globals.contents().clone_list() {
        if global.interface == "wl_output" {
            app.add_output(registry, global.name, global.version, &qh);
        }
    }
    notify(&globals, cfg, &qh)?;
    queue.roundtrip(&mut app).map_err(|e| e.to_string())?;
    let monitors = Monitors { conn: conn.clone(), outputs };
    std::thread::spawn(move || {
        let error = loop {
            if let Err(error) = queue.blocking_dispatch(&mut app) {
                break error;
            }
        };
        eprintln!("isla-idle: the compositor went away: {error}");
        std::process::exit(1);
    });
    Ok(monitors)
}
