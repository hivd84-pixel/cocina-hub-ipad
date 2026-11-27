#!/bin/bash
set -e
cd "$(dirname "$0")/.."

echo "Compilando Cocina Hub para vista previa en Mac (1024x768)..."
mkdir -p build/CocinaHub.app/Contents/MacOS

cat > build/CocinaHub.app/Contents/Info.plist << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key>
    <string>KitchenHub</string>
    <key>CFBundleIdentifier</key>
    <string>com.cocinahub.macpreview</string>
    <key>CFBundleName</key>
    <string>Cocina Hub</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0.0</string>
    <key>LSMinimumSystemVersion</key>
    <string>13.0</string>
    <key>NSHighResolutionCapable</key>
    <true/>
</dict>
</plist>
EOF

swiftc \
  -target x86_64-apple-macosx13.0 \
  -sdk /Library/Developer/CommandLineTools/SDKs/MacOSX.sdk \
  -parse-as-library \
  -O \
  -o build/CocinaHub.app/Contents/MacOS/KitchenHub \
  $(find Sources/KitchenHub -name '*.swift' | sort) \
  -framework SwiftUI -framework AppKit -framework AVFoundation -framework Network

echo "Abriendo Cocina Hub..."
open build/CocinaHub.app
