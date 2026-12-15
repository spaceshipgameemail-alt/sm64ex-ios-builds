# iOS build

Public CI compiles ARM64 SDL2 and the host asset tools without game data. It does not produce or distribute a game IPA. Full builds require your own authorized US ROM; do not commit game assets or ROMs to GitHub or publish the resulting app.

For a personal local build on macOS with Xcode, install GNU make, coreutils, CMake and Ninja, supply your authorized baserom.us.z64 locally, then run `bash scripts/build-iphone.sh`. The experimental unsigned output is build/SM64-iOS-unsigned.ipa. It still requires valid iOS signing.

A manually dispatched workflow can build an IPA only in a private repository with authorized private build input configured as the AUTHORIZED_ROM_URL secret. Do not use an untrusted URL or publish the resulting artifact. This public fork only runs the dependency preflight.

The fork retains SDL2 input mappings, prevents fullscreen from being turned off on iOS, avoids mixing pixel and point window dimensions, and hides touch input in Auto mode while a recognized gamepad is attached. Always and Never modes remain available. Device compatibility and aspect ratio require testing on actual hardware.
