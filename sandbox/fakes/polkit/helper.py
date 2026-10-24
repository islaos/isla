#!/usr/bin/env python3
# isla-sandbox's polkit-agent-helper-1: speaks the real helper's stdin and stdout protocol, takes only test passwords, and reports a success to the sandbox's fake polkitd.
#
# isla-system runs it as the helper inside a sandbox (`ISLA_POLKIT_HELPER`,
# set by `isla-sandbox start --with-system-fakes`): `helper.py USER`, the
# cookie on stdin's first line, then one line per prompt, as
# polkit-agent-helper-1 does. Passwords:
#   isla-test     SUCCESS (AuthenticationAgentResponse2 to the fake polkitd)
#   isla-otp      then "Verification code: " (echo on), 123456 succeeds
#   isla-locked   PAM_ERROR_MSG "The account is locked due to 3 failed logins.", FAILURE
#   isla-hang     never answers (the agent's helper timeout)
#   anything else FAILURE after 1 s, as pam_unix's delay
# The PAM stack it plays is `fake polkit pam MODE` (a file beside
# ISLA_POLKIT_HELPER): `password` (the default) asks at once; `info-first`
# says "Place your finger on the fingerprint reader" and asks 2 s later, as
# pam_fprintd before pam_unix; `refuse` says the account is locked and
# fails before asking, as pam_faillock's preauth.
# Refuses to run unless DBUS_SYSTEM_BUS_ADDRESS is a sandbox's own bus.
import os
import sys
import time

import dbus

POLKIT = ("org.freedesktop.PolicyKit1", "/org/freedesktop/PolicyKit1/Authority")


def say(line):
    sys.stdout.write(line + "\n")
    sys.stdout.flush()


def ask(prompt, echo):
    say(("PAM_PROMPT_ECHO_ON " if echo else "PAM_PROMPT_ECHO_OFF ") + prompt)
    line = sys.stdin.readline()
    if not line:
        sys.exit(1)
    return line.rstrip("\n")


def succeed(cookie):
    uid = dbus.UInt32(int(os.getuid()))
    identity = dbus.Struct(("unix-user", {"uid": dbus.UInt32(uid, variant_level=1)}), signature="sa{sv}")
    authority = dbus.SystemBus().get_object(*POLKIT)
    authority.AuthenticationAgentResponse2(uid, cookie, identity, dbus_interface="org.freedesktop.PolicyKit1.Authority")
    say("SUCCESS")


def mode():
    helper = os.environ.get("ISLA_POLKIT_HELPER", "")
    try:
        with open(os.path.join(os.path.dirname(helper), "polkit-helper.mode"), encoding="utf-8") as f:
            return f.read().strip()
    except OSError:
        return "password"


def main():
    if "/tmp/isla-" not in os.environ.get("DBUS_SYSTEM_BUS_ADDRESS", "") or len(sys.argv) != 2:
        say("FAILURE")
        return
    cookie = sys.stdin.readline().strip()
    stack = mode()
    if stack == "refuse":
        say("PAM_ERROR_MSG The account is locked due to 3 failed logins.")
        say("FAILURE")
        return
    if stack == "info-first":
        say("PAM_TEXT_INFO Place your finger on the fingerprint reader")
        time.sleep(2)
    password = ask("Password: ", False)
    if password == "isla-test":
        succeed(cookie)
    elif password == "isla-otp":
        if ask("Verification code: ", True) == "123456":
            succeed(cookie)
        else:
            say("FAILURE")
    elif password == "isla-locked":
        say("PAM_ERROR_MSG The account is locked due to 3 failed logins.")
        say("FAILURE")
    elif password == "isla-hang":
        sys.stdin.read()
    else:
        time.sleep(1)
        say("FAILURE")


if __name__ == "__main__":
    main()
