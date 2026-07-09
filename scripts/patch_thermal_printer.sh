#!/bin/bash
# Patches thermal_printer plugin for AGP 8+ (adds namespace to build.gradle)
# Run after: flutter pub get
# Note: Patch is lost on flutter pub get; re-run this script if build fails.

CACHE_PATH="$HOME/.pub-cache/hosted/pub.dev/thermal_printer-1.0.5/android/build.gradle"

if [ ! -f "$CACHE_PATH" ]; then
  echo "thermal_printer not found. Run: flutter pub get"
  exit 1
fi

if grep -q 'namespace "com.codingdevs.thermal_printer"' "$CACHE_PATH"; then
  echo "thermal_printer already patched."
  exit 0
fi

# Add namespace after "android {" line
if [[ "$OSTYPE" == "darwin"* ]]; then
  sed -i '' 's/android {/android {\n    namespace "com.codingdevs.thermal_printer"/' "$CACHE_PATH"
else
  sed -i 's/android {/android {\n    namespace "com.codingdevs.thermal_printer"/' "$CACHE_PATH"
fi

echo "Patched thermal_printer for AGP 8+."
