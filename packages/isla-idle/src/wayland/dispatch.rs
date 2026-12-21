//! The Wayland event handlers of wayland/: outputs coming and going, idle
//! notifications, output power failures.

use wayland_client::globals::GlobalListContents;
use wayland_client::protocol::{wl_output::WlOutput, wl_registry, wl_seat::WlSeat};
use wayland_client::{Connection, Dispatch, QueueHandle, delegate_noop};
use wayland_protocols::ext::idle_notify::v1::client::ext_idle_notification_v1::{
    self, ExtIdleNotificationV1,
};
use wayland_protocols::ext::idle_notify::v1::client::ext_idle_notifier_v1::ExtIdleNotifierV1;
use wayland_protocols_wlr::output_power_management::v1::client::zwlr_output_power_manager_v1::ZwlrOutputPowerManagerV1;
use wayland_protocols_wlr::output_power_management::v1::client::zwlr_output_power_v1::{
    self, ZwlrOutputPowerV1,
};

use super::App;
use crate::machine::{Event, Listener};

impl Dispatch<wl_registry::WlRegistry, GlobalListContents> for App {
    fn event(
        app: &mut App,
        registry: &wl_registry::WlRegistry,
        event: wl_registry::Event,
        _: &GlobalListContents,
        _: &Connection,
        qh: &QueueHandle<App>,
    ) {
        match event {
            wl_registry::Event::Global { name, interface, version } if interface == "wl_output" => {
                app.add_output(registry, name, version, qh);
            }
            wl_registry::Event::GlobalRemove { name } => {
                let mut outputs = app.outputs.lock().unwrap_or_else(|e| e.into_inner());
                outputs.retain(|(n, power)| {
                    let keep = *n != name;
                    if !keep {
                        power.destroy();
                    }
                    keep
                });
            }
            _ => {}
        }
    }
}

impl Dispatch<ExtIdleNotificationV1, Listener> for App {
    fn event(
        app: &mut App,
        _: &ExtIdleNotificationV1,
        event: ext_idle_notification_v1::Event,
        listener: &Listener,
        _: &Connection,
        _: &QueueHandle<App>,
    ) {
        let _ = match event {
            ext_idle_notification_v1::Event::Idled => app.tx.send(Event::Idled(*listener)),
            ext_idle_notification_v1::Event::Resumed => app.tx.send(Event::Resumed(*listener)),
            _ => Ok(()),
        };
    }
}

impl Dispatch<ZwlrOutputPowerV1, ()> for App {
    fn event(
        app: &mut App,
        power: &ZwlrOutputPowerV1,
        event: zwlr_output_power_v1::Event,
        _: &(),
        _: &Connection,
        _: &QueueHandle<App>,
    ) {
        if let zwlr_output_power_v1::Event::Failed = event {
            app.outputs.lock().unwrap_or_else(|e| e.into_inner()).retain(|(_, p)| p != power);
            power.destroy();
        }
    }
}

delegate_noop!(App: ignore WlOutput);
delegate_noop!(App: ignore WlSeat);
delegate_noop!(App: ExtIdleNotifierV1);
delegate_noop!(App: ZwlrOutputPowerManagerV1);
