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
# optional native module. shell.qml starts it once and keeps it, with a pipe
# on stdin that it never writes to: the helper exits when that pipe closes.
# Usage: activation.py BUS_NAME
import sys

import gi

gi.require_version("Gio", "2.0")
from gi.repository import Gio, GLib  # noqa: E402

try:  # GLib 2.80 moved the Unix helpers to GLibUnix
    gi.require_version("GLibUnix", "2.0")
    from gi.repository.GLibUnix import fd_add_full  # noqa: E402
except (ImportError, ValueError):
    fd_add_full = GLib.unix_fd_add_full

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

loop = GLib.MainLoop()


def on_stdin(fd, condition):
    # The launcher's end of the pipe closed: qs is gone, however it went (even
    # before this started, or by SIGKILL), so stop holding the name for it.
    loop.quit()
    return GLib.SOURCE_REMOVE


fd_add_full(GLib.PRIORITY_DEFAULT, 0, GLib.IOCondition.IN | GLib.IOCondition.HUP | GLib.IOCondition.ERR, on_stdin)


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
    elif method == "Open":
        # No files to open here: just show the launcher.
        say("open")
    else:
        # Activate is what the shortcut and the app menu send.
        say("toggle")
    invocation.return_value(None)


def on_bus(conn, name):
    conn.register_object(PATH, Gio.DBusNodeInfo.new_for_xml(INTERFACE).interfaces[0], on_call)


def on_lost(conn, name):
    if conn is None:
        # The bus is gone; shell.qml starts a new helper later.
        loop.quit()
        return
    # Another instance (say a copy from scripts/run.sh) has the name. Stay
    # queued: the bus hands the name over the moment that one lets it go.
    print(f"activation: {NAME} is taken; waiting for it", file=sys.stderr, flush=True)


Gio.bus_own_name(Gio.BusType.SESSION, NAME, Gio.BusNameOwnerFlags.NONE, on_bus, None, on_lost)
loop.run()
