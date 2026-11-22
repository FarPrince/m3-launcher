#!/usr/bin/python3 -I
# Owns the launcher's D-Bus name for shell.qml and prints one line per request
# ("toggle", "open" or "close"), which shell.qml reads from the pipe.
#
# The launcher's desktop entry is DBusActivatable, so KDE's global shortcut
# service calls org.freedesktop.Application.Activate on this name instead of
# starting a process (a systemd scope, bash, then "qs ipc call"). That spawn
# took long enough that the first letters typed after the shortcut reached the
# window behind the launcher. A separate process because Quickshell cannot own
# a D-Bus name, and Python (GLib's D-Bus) so it needs no build, unlike the
# optional native module. shell.qml starts it once and keeps it.
# Usage: activation.py BUS_NAME
import ctypes
import signal
import sys

import gi

gi.require_version("Gio", "2.0")
from gi.repository import Gio, GLib  # noqa: E402

NAME = sys.argv[1]
PATH = "/" + NAME.replace(".", "/").replace("-", "_")
INTERFACE = """
<node>
  <interface name="org.freedesktop.Application">
    <method name="Activate"><arg type="a{sv}" direction="in"/></method>
    <method name="Open"><arg type="as" direction="in"/><arg type="a{sv}" direction="in"/></method>
    <method name="ActivateAction">
      <arg type="s" direction="in"/><arg type="av" direction="in"/><arg type="a{sv}" direction="in"/>
    </method>
  </interface>
</node>"""
ACTIONS = {"toggle", "open", "close"}

# Die with the launcher (SIGTERM, whose default ends the process, when qs
# goes), so a stale helper never keeps the name while nothing is listening.
ctypes.CDLL(None, use_errno=True).prctl(1, signal.SIGTERM)  # PR_SET_PDEATHSIG
loop = GLib.MainLoop()


def say(line):
    try:
        print(line, flush=True)
    except BrokenPipeError:
        loop.quit()


def on_call(conn, sender, path, iface, method, params, invocation):
    if method == "ActivateAction":
        action = params.unpack()[0]
        if action not in ACTIONS:
            invocation.return_dbus_error("org.freedesktop.DBus.Error.InvalidArgs", f"no action {action}")
            return
        say(action)
    else:
        # Activate is what the shortcut and the app menu send; Open has no
        # files to open here, so it does the same.
        say("toggle")
    invocation.return_value(None)


def on_bus(conn, name):
    conn.register_object(PATH, Gio.DBusNodeInfo.new_for_xml(INTERFACE).interfaces[0], on_call)


def on_lost(conn, name):
    # Another instance has the name (or the bus is gone): leave it to that one.
    print(f"activation: could not own {NAME}", file=sys.stderr, flush=True)
    loop.quit()


Gio.bus_own_name(Gio.BusType.SESSION, NAME, Gio.BusNameOwnerFlags.NONE, on_bus, None, on_lost)
loop.run()
