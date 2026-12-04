@echo off
REM Build script for Windows
REM Requires Godot 4.x in PATH or set GODOT_PATH

set GODOT=godot
if not "%GODOT_PATH%"=="" set GODOT="%GODOT_PATH%"

echo Building Wall Around the World for Windows...
echo Using Godot: %GODOT%

REM Create builds directory
if not exist builds mkdir builds

REM Export Windows executable
%GODOT% --headless --export-release "Windows Desktop" builds/WallAroundTheWorld_Windows.exe

if errorlevel 1 (
    echo Build failed!
    exit /b 1
)

echo.
echo Build successful!
echo Output: builds/WallAroundTheWorld_Windows.exe
echo.
echo Creating ZIP for distribution...

REM Create distribution ZIP
cd builds
powershell -Command "Compress-Archive -Path 'WallAroundTheWorld_Windows.exe' -DestinationPath 'WallAroundTheWorld_Windows.zip' -Force"
cd ..

echo Distribution package: builds/WallAroundTheWorld_Windows.zip
echo.
echo Note: Without code signing, Windows SmartScreen will show a warning.
echo Users need to click "More info" -> "Run anyway" to launch.