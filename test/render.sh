#!/bin/bash
# Render the launcher to a PNG with no display connection, so nothing appears
# on screen. Usage: test/render.sh out.png [query] [config.json]
# M3_RENDER_RUNNER=<runner id> limits results to one runner (see README).
set -eu
here=$(cd "$(dirname "$0")" && pwd)
out=$(realpath "${1:?output png}")
config=${3:-/dev/null}
env -u WAYLAND_DISPLAY -u DISPLAY QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software \
    M3_RENDER_OUT="$out" M3_RENDER_QUERY="${2:-}" M3_LAUNCHER_CONFIG="$(realpath "$config")" \
    timeout 40 qs -p "$here/../render-test.qml" 2>&1 | grep -v -E 'kf\.i18n|INFO' || true
