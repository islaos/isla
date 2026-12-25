# Ending a connection for nm_activation.py: Device.Disconnect and Manager.DeactivateConnection take the active connection down as NetworkManager does.
import dbus
import dbusmock
from dbusmock.templates import networkmanager as nm
from nm_objects import device_of_active, end_active, refresh_global, set_device

REASON_USER_DISCONNECTED = 2
REASON_USER_REQUESTED = 39  # NM_DEVICE_STATE_REASON_USER_REQUESTED


def drop(manager, dev_path, reason):
    """The device's connection ends by request: DEACTIVATED, the device DISCONNECTED, the state global again."""
    end_active(manager, dev_path, REASON_USER_DISCONNECTED)
    set_device(dev_path, nm.DeviceState.DISCONNECTED, reason)
    refresh_global(manager)


def disconnect(device):
    """Device.Disconnect."""
    drop(dbusmock.get_object(nm.MANAGER_OBJ), device.path, REASON_USER_REQUESTED)


def deactivate(manager, active_path):
    """Manager.DeactivateConnection: as Disconnect on the device that runs it."""
    dev_path = device_of_active(manager, active_path)
    if dev_path is None:
        raise dbus.exceptions.DBusException(
            f"{active_path} is not active", name=nm.MANAGER_IFACE + ".ConnectionNotActive"
        )
    drop(manager, dev_path, REASON_USER_REQUESTED)
