#!/bin/bash
# Copies the repo's sources (no build outputs) from this laptop to the Ubuntu VM (~/Github/GMScreenCapture).
# sync.sh core copies only the C++ sources and the tests.
set -e
cd "$(dirname "$0")/../../.."
FROM=GMScreenCapture
[ "$1" = core ] && FROM="GMScreenCapture/tests GMScreenCapture/source/GMScreenCapture_gml/extensions/GMScreenCapture/source/src"
tar cf - --exclude=out --exclude='_work*' --exclude='*.dll' --exclude='*.dylib' --exclude='*.so' --exclude='*.zip' \
  --exclude='*.xcframework' --exclude='*.wasm' --exclude=.git $FROM | ssh ${LINUX_HOST:?the ssh name of the Linux machine} 'mkdir -p ~/Github && cd ~/Github && tar xf -' 2>/dev/null
