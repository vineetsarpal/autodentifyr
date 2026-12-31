#!/bin/sh
set -eu

config="$SCRIPT_INPUT_FILE_0"
info="$SCRIPT_INPUT_FILE_1"
scheme=$(plutil -extract REVERSED_CLIENT_ID raw -expect string "$config" 2>/dev/null || true)

# Remove only our own entry if the developer switched Firebase projects.
count=$(plutil -extract CFBundleURLTypes raw -expect array "$info" 2>/dev/null || echo 0)
while [ "$count" -gt 0 ]; do
  count=$((count - 1))
  key="CFBundleURLTypes.$count"
  name=$(plutil -extract "$key.CFBundleURLName" raw "$info" 2>/dev/null || true)
  if [ "$name" = "Google Sign-In" ]; then
    plutil -remove "$key" "$info"
  fi
done

if [ -z "$scheme" ]; then
  echo "warning: Google Sign-In is unavailable. Download GoogleService-Info.plist with REVERSED_CLIENT_ID after enabling Google Sign-In in Firebase."
else
  if ! plutil -type CFBundleURLTypes "$info" >/dev/null 2>&1; then
    plutil -insert CFBundleURLTypes -array "$info"
  fi
  plutil -insert CFBundleURLTypes.0 -json '{"CFBundleURLName":"Google Sign-In","CFBundleTypeRole":"Editor","CFBundleURLSchemes":[]}' "$info"
  plutil -insert CFBundleURLTypes.0.CFBundleURLSchemes.0 -string "$scheme" "$info"
fi

# Xcode owns the processed Info.plist output. Track this phase separately.
touch "$SCRIPT_OUTPUT_FILE_0"
