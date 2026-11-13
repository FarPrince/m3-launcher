#!/bin/bash
# Compile the launcher's shaders to .qsb (Qt's shader bundle), next to their
# sources. The .qsb files are committed, so building the launcher or its RPM
# doesn't need Qt's shader tools; run this after changing a shader.
set -eu
cd "$(dirname "$0")/../assets/shaders"
qsb=$(command -v qsb6 || command -v qsb || echo /usr/lib64/qt6/bin/qsb)
for src in *.frag; do
    "$qsb" --glsl "100 es,120,150" --hlsl 50 --msl 12 -o "$src.qsb" "$src"
    echo "built $src.qsb"
done
