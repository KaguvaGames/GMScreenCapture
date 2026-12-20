#!/bin/bash
# Copies the repo's sources (no build outputs) from this laptop to the Mac mini (~/Github/GMScreenCapture).
set -e
cd "$(dirname "$0")/../../.."
tar cf - --exclude=out --exclude='_work*' --exclude='*.dll' --exclude='*.dylib' --exclude='*.so' --exclude='*.zip' \
  --exclude='*.xcframework' --exclude=.git GMScreenCapture \
  | ssh ${MAC:?the ssh name of the Mac} 'mkdir -p ~/Github && cd ~/Github && tar xf -'
