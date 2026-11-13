#!/bin/bash
# Build the binary and source RPMs from the committed HEAD into ./dist.
# Usage: packaging/build-rpm.sh
set -eu
repo=$(cd "$(dirname "$0")/.." && pwd)
version=$(sed -n 's/^Version: *//p' "$repo/packaging/m3-launcher.spec")
top=$(mktemp -d)
trap 'rm -rf "$top"' EXIT
mkdir -p "$top/SOURCES" "$repo/dist"
git -C "$repo" archive --format=tar.gz --prefix="m3-launcher-$version/" \
    -o "$top/SOURCES/m3-launcher-$version.tar.gz" HEAD
rpmbuild --define "_topdir $top" -ba "$repo/packaging/m3-launcher.spec"
find "$top/RPMS" "$top/SRPMS" -name '*.rpm' -exec cp -v {} "$repo/dist/" \;
