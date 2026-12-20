#!/bin/bash
# Copies what extgen generated on the Mac (and the Mac/iOS binaries) back into this repo.
# Run it after every extgen run, before the next sync_to_mac.sh / sync_to_windows.sh: those send this repo's
# GMScreenCapture.yy, which must be the one extgen patched.
set -e
cd "$(dirname "$0")/../../.."
E=GMScreenCapture/source/GMScreenCapture_gml/extensions/GMScreenCapture
ssh ${MAC:?the ssh name of the Mac} "cd ~/Github && tar cf - GMScreenCapture/docs GMScreenCapture/source/GMScreenCapture_gml/scripts/GMScreenCapture_API GMScreenCapture/source/GMScreenCapture_gml/scripts/ExtensionCore_api \
  $E/GMScreenCapture.yy $E/injections $E/AndroidSource/Java $E/source/code_gen $E/source/cmake $E/source/CMakeLists.txt \
  $E/source/CMakePresets.json $E/source/extgen.schema.json \
  \$(ls -d $E/libGMScreenCapture.dylib $E/iOSSourceFromMac 2>/dev/null)" | tar xf -
