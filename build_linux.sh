#!/bin/bash
# Build script for Linux
# Requires Godot 4.x in PATH or set GODOT_PATH

GODOT=${GODOT_PATH:-godot}

echo "Building Wall Around the World for Linux..."
echo "Using Godot: $GODOT"

# Create builds directory
mkdir -p builds

# Export Linux
$GODOT --headless --export-release "Linux/X11" builds/WallAroundTheWorld_Linux.x86_64

if [ $? -ne 0 ]; then
    echo "Build failed!"
    exit 1
fi

# Make executable
chmod +x builds/WallAroundTheWorld_Linux.x86_64

echo ""
echo "Build successful!"
echo "Output: builds/WallAroundTheWorld_Linux.x86_64"

# Create tarball for distribution
cd builds
tar -czf WallAroundTheWorld_Linux.tar.gz WallAroundTheWorld_Linux.x86_64
cd ..

echo "Distribution package: builds/WallAroundTheWorld_Linux.tar.gz"