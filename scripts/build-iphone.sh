#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
root="$PWD"
work="${RUNNER_TEMP:-${TMPDIR:-/tmp}}/sm64-ios-deps"
mkdir -p "$work"
sdk="$(xcrun --sdk iphoneos --show-sdk-path)"
if [[ ! -d "$work/SDL/.git" ]]; then
  git clone --quiet --depth 1 --branch release-2.30.12 https://github.com/libsdl-org/SDL.git "$work/SDL"
fi
test "$(git -C "$work/SDL" rev-parse HEAD)" = 8236e01a9f758d15927624925c6043f84d8a261f
cmake -S "$work/SDL" -B "$work/sdl-build" -G Ninja \
  -DCMAKE_SYSTEM_NAME=iOS -DCMAKE_OSX_SYSROOT=iphoneos \
  -DCMAKE_OSX_ARCHITECTURES=arm64 -DCMAKE_OSX_DEPLOYMENT_TARGET=13.2 \
  -DCMAKE_BUILD_TYPE=Release -DSDL_SHARED=OFF -DSDL_STATIC=ON -DSDL_TEST=OFF
cmake --build "$work/sdl-build" --config Release
mkdir -p "$work/include" "$work/lib"
ln -sfn "$work/SDL/include" "$work/include/SDL2"
lib="$(find "$work/sdl-build" -name libSDL2.a -print -quit)"
test -n "$lib"
cp "$lib" "$work/lib/libSDL2.a"
xcrun lipo -verify_arch arm64 "$work/lib/libSDL2.a"
gmake -C tools -j2 CC=clang CXX=clang++
if [[ "${1:-}" == "--preflight" ]]; then
  echo "iOS SDL2 and host tools built; game assets not used."
  exit 0
fi
if [[ ! -f baserom.us.z64 ]]; then
  echo "A personally authorized US game ROM is required locally; do not commit it." >&2
  exit 1
fi
export CC="clang -arch arm64 -mios-version-min=13.2 -fobjc-weak -isysroot $sdk -DUSE_GLES -DTARGET_OS_IOS"
export CXX="clang++ -arch arm64 -mios-version-min=13.2 -fobjc-weak -std=c++11 -isysroot $sdk -DUSE_GLES -DTARGET_OS_IOS"
export IOSINCLUDE="$work/include"
export IOSLIBS="$work/lib"
gmake -j4 VERSION=us TARGET_IOS=1 TARGET_OS_IOS=1 DEBUG=0 COMPARE=0 TOOLS_CC=clang TOOLS_CXX=clang++
stage="$root/build/ios-package"
app="$stage/Payload/sm64ios.app"
rm -rf "$stage"
mkdir -p "$app"
cp build/us_pc/sm64ios "$app/sm64ios"
cp -R build/us_pc/Base.lproj "$app/"
rsync -a --exclude=README.md --exclude=.gitignore ios/ "$app/"
xcrun actool sm64ios/sm64ios/Assets.xcassets --compile "$app" \
  --platform iphoneos --minimum-deployment-target 13.2 --target-device iphone --target-device ipad \
  --output-partial-info-plist "$stage/asset-info.plist"
cat > "$app/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>com.sm64.iosbuilds</string>
<key>CFBundleName</key><string>SM64</string>
<key>CFBundleDisplayName</key><string>SM64</string>
<key>CFBundleExecutable</key><string>sm64ios</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>1.0</string>
<key>CFBundleVersion</key><string>1</string>
<key>MinimumOSVersion</key><string>13.2</string>
<key>LSRequiresIPhoneOS</key><true/>
<key>UIDeviceFamily</key><array><integer>1</integer><integer>2</integer></array>
<key>UIRequiresFullScreen</key><true/>
<key>UIStatusBarHidden</key><true/>
<key>UIFileSharingEnabled</key><true/>
<key>UILaunchStoryboardName</key><string>LaunchScreen</string>
<key>UIMainStoryboardFile</key><string>Main</string>
<key>UISupportedInterfaceOrientations</key><array><string>UIInterfaceOrientationLandscapeLeft</string><string>UIInterfaceOrientationLandscapeRight</string></array>
</dict></plist>
PLIST
plutil -lint "$app/Info.plist"
xcrun lipo -verify_arch arm64 "$app/sm64ios"
(cd "$stage" && zip -qry "$root/build/SM64-iOS-unsigned.ipa" Payload)
unzip -tq "$root/build/SM64-iOS-unsigned.ipa"
echo "Local unsigned IPA: build/SM64-iOS-unsigned.ipa"
