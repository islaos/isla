# isla-sandbox power profiles: dbusmock's power-profiles-daemon (>= 0.20) template whose holds switch the active profile and announce it, as the daemon does.
#
# Loaded by `isla-sandbox start --with-system-fakes` and driven by
# `isla-sandbox fake power ...`. The stock HoldProfile only records the hold;
# here a hold switches ActiveProfile to the held profile (power-saver wins
# over performance), releasing the last one restores the profile from
# before, and both emit PropertiesChanged. Setting ActiveProfile by hand
# releases every hold (ProfileReleased for each) and rejects unknown names,
# as the daemon does. Unlike the daemon, a hold outlives its caller's bus
# name, so the driver can leave one behind.
import dbus
from dbusmock import mockobject
from dbusmock.templates import upower_power_profiles_daemon as ppd
from dbusmock.templates.upower_power_profiles_daemon import *  # noqa: F403 (bus names, Mock methods)


def load(mock, parameters):
    ppd.load(mock, parameters)
    mock.isla_before = None
    mock.AddMethods(
        ppd.MAIN_IFACE,
        [
            ("HoldProfile", "sss", "u", hold),
            ("ReleaseProfile", "u", "", release),
        ],
    )
    mock.AddMethod(dbus.PROPERTIES_IFACE, "Set", "ssv", "", set_property)


def holds_value(mock):
    return dbus.Array(
        [dbus.Dictionary(h, signature="sv") for h in mock.holds.values()],
        signature="a{sv}",
    )


def held_profile(mock):
    profiles = {h["Profile"] for h in mock.holds.values()}
    if "power-saver" in profiles:
        return "power-saver"
    return "performance" if profiles else None


def announce(mock):
    active = mock.Get(ppd.MAIN_IFACE, "ActiveProfile")
    wanted = held_profile(mock) or mock.isla_before or active
    if not mock.holds:
        mock.isla_before = None
    mock.UpdateProperties(
        ppd.MAIN_IFACE,
        {"ActiveProfile": dbus.String(wanted), "ActiveProfileHolds": holds_value(mock)},
    )


def hold(mock, profile, reason, application_id):
    if profile not in ("performance", "power-saver"):
        raise dbus.exceptions.DBusException(
            "Only profiles 'performance' and 'power-saver' can be a hold", name=ppd.MAIN_IFACE + ".InvalidArgs"
        )
    if not mock.holds:
        mock.isla_before = str(mock.Get(ppd.MAIN_IFACE, "ActiveProfile"))
    mock.cookie += 1
    mock.holds[mock.cookie] = {"Profile": profile, "Reason": reason, "ApplicationId": application_id}
    announce(mock)
    return dbus.UInt32(mock.cookie)


def release(mock, cookie):
    if cookie not in mock.holds:
        raise dbus.exceptions.DBusException(f"No hold with cookie {cookie}", name=ppd.MAIN_IFACE + ".InvalidArgs")
    mock.holds.pop(cookie)
    announce(mock)


def set_property(mock, interface, name, value):
    """Properties.Set: ActiveProfile as the daemon takes it, anything else as dbusmock does."""
    if interface != ppd.MAIN_IFACE or name != "ActiveProfile":
        mockobject.DBusMockObject.Set(mock, interface, name, value)
        return
    names = [str(p["Profile"]) for p in mock.Get(ppd.MAIN_IFACE, "Profiles")]
    if str(value) not in names:
        raise dbus.exceptions.DBusException(f"Invalid profile name '{value}'", name="org.freedesktop.DBus.Error.InvalidArgs")
    for cookie in list(mock.holds):
        mock.holds.pop(cookie)
        mock.EmitSignal(ppd.MAIN_IFACE, "ProfileReleased", "u", [dbus.UInt32(cookie)])
    mock.isla_before = None
    mock.UpdateProperties(
        ppd.MAIN_IFACE,
        {"ActiveProfile": dbus.String(value), "ActiveProfileHolds": holds_value(mock)},
    )

