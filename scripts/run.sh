#!/bin/bash
# Start the launcher in the background. Adds the native blur module to the QML import path.
here=$(cd "$(dirname "$(readlink -f "$0")")" && pwd)
export QML_IMPORT_PATH="$here/../native/build/qml${QML_IMPORT_PATH:+:$QML_IMPORT_PATH}"
exec /usr/bin/qs -p "$here/.." "$@"
