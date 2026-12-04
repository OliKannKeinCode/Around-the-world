#!/bin/bash
# Build script for macOS
# Requires Godot 4.x in PATH or set GODOT_PATH

GODOT=${GODOT_PATH:-godot}

echo "Building Wall Around the World for macOS..."
echo "Using Godot: $GODOT"

# Create builds directory
mkdir -p builds

# Export macOS app
$GODOT --headless --export-release "macOS" builds/WallAroundTheWorld_macos.zip

if [ $? -ne 0 ]; then
    echo "Build failed!"
    exit 1
fi

echo ""
echo "Build successful!"
echo "Output: builds/WallAroundTheWorld_macos.zip"

# Extract for testing
cd builds
unzip -o WallAroundTheWorld_macos.zip
cd ..

echo ""
echo "Note: Without code signing and notarization, macOS Gatekeeper will block the app."
echo "To run locally: right-click the .app -> Open"
echo "For distribution: codesign and notarize the app before packaging."
echo ""
echo "Code signing example:"
echo "  codesign --deep --force --verify --verbose --sign \"Developer ID Application: Your Name\" builds/WallAroundTheWorld_macos.app"
echo "  xcrun notarytool submit builds/WallAroundTheWorld_macos.zip --apple-id your@email.com --team-id TEAMID --wait"
echo "  xcrun stapler staple builds/WallAroundTheWorld_macos.app"