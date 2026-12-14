#!/bin/bash
# Compile VConv.app, y copie le script vconv, signe (ad hoc) et installe dans
# ~/Applications. Usage : ./build.sh [--no-install]
set -eu
root=$(cd "$(dirname "$0")" && pwd)
cd "$root"
. app/env.sh

install=1
[ "${1:-}" = --no-install ] && install=0

swift build -c release --package-path app
bin=$(swift build -c release --package-path app --show-bin-path)/VConv

app=build/VConv.app
[ -d "$app" ] && rm -R "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$bin" "$app/Contents/MacOS/VConv"
cp app/Resources/Info.plist "$app/Contents/Info.plist"
cp app/Resources/AppIcon.icns "$app/Contents/Resources/AppIcon.icns"
# Langues déclarées (en, fr) : macOS traduit alors aussi les menus standards.
for l in app/Resources/*.lproj; do cp -R "$l" "$app/Contents/Resources/"; done
cp vconv "$app/Contents/Resources/vconv"
chmod +x "$app/Contents/Resources/vconv"
codesign --force --sign - --deep "$app"
codesign -v "$app"
echo "construit : $root/$app"

if [ "$install" -eq 1 ]; then
  dest="$HOME/Applications/VConv.app"
  mkdir -p "$HOME/Applications"
  [ -d "$dest" ] && rm -R "$dest"
  ditto "$app" "$dest"
  /System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "$dest"
  echo "installé : $dest"
fi
