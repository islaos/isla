# The adapter of isla_bluez.py as bluetoothd keeps it: PowerState beside Powered, discovery that sets Discovering, Discoverable refused while not powered and dropped as the power goes, an empty Alias back to the system name.
#
# The stock template has no PowerState (Quickshell's adapter `state` reads
# it: without it the adapter is never Enabled); its Start and
# StopDiscovery raise without a discovery filter set and never emit; and
# it takes Discoverable on a powered off adapter, where bluetoothd answers
# org.bluez.Error.NotReady (and clears Discoverable when Powered goes
# false); and it keeps an empty Alias, which bluetoothd turns back into the
# adapter's Name. install() fixes all four on hci0.
import dbus
from dbusmock.templates import bluez5
from gi.repository import GLib


class AdapterProps(dict):
    """hci0's Adapter1 properties: Set goes through __setitem__."""

    def __init__(self, adapter, props):
        super().__init__(props)
        self.adapter = adapter

    def emit(self, changed):
        changed = dbus.Dictionary(changed, signature="sv")
        self.adapter.EmitSignal(
            dbus.PROPERTIES_IFACE,
            "PropertiesChanged",
            "sa{sv}as",
            [bluez5.ADAPTER_IFACE, changed, dbus.Array([], signature="s")],
        )

    def __setitem__(self, name, value):
        if name == "Discoverable" and value and not self.get("Powered"):
            raise dbus.exceptions.DBusException("Not Ready", name="org.bluez.Error.NotReady")
        if name == "Alias" and str(value) == "":
            # Set reports the value it was given ("") after this returns:
            # the Name it became goes out right after that.
            value = dbus.String(self.get("Name", ""))
            GLib.idle_add(lambda: self.emit({"Alias": value}) and False)
        super().__setitem__(name, value)
        if name != "Powered":
            return
        changed = {"PowerState": dbus.String("on" if value else "off")}
        if not value and self.get("Discoverable"):
            changed["Discoverable"] = dbus.Boolean(False)
        for key, val in changed.items():
            super().__setitem__(key, val)
        self.emit(changed)


def start_discovery(adapter):
    adapter.UpdateProperties(bluez5.ADAPTER_IFACE, {"Discovering": dbus.Boolean(True)})


def stop_discovery(adapter):
    adapter.UpdateProperties(bluez5.ADAPTER_IFACE, {"Discovering": dbus.Boolean(False)})


def install(adapter, install_method):
    """Puts the guarded properties and the discovery methods on hci0; install_method is isla_bluez's install."""
    props = AdapterProps(adapter, adapter.props[bluez5.ADAPTER_IFACE])
    dict.__setitem__(props, "PowerState", dbus.String("on" if props.get("Powered") else "off"))
    adapter.props[bluez5.ADAPTER_IFACE] = props
    for name, fn in (("StartDiscovery", start_discovery), ("StopDiscovery", stop_discovery)):
        install_method(
            adapter,
            bluez5.ADAPTER_IFACE,
            name,
            dbus.service.method(bluez5.ADAPTER_IFACE, in_signature="", out_signature="")(fn),
        )
