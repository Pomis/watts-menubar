#!/bin/sh
# Builds and installs ~/Applications/Watts.app
set -e
cd "$(dirname "$0")"
A="$HOME/Applications/Watts.app"
mkdir -p "$A/Contents/MacOS"
clang -O2 -fobjc-arc -Wno-four-char-constants -mmacosx-version-min=13.0 main.m \
  -framework Cocoa -framework IOKit -framework ServiceManagement -o "$A/Contents/MacOS/Watts"
cp Info.plist "$A/Contents/"
codesign --force -s - "$A"
