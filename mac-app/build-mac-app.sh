#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
BUILD_OUT="${SCRIPT_DIR}/build"
APP_NAME="BE7000 Cafe.app"
APP_BUNDLE="${BUILD_OUT}/${APP_NAME}"
ICON_SRC="${PROJECT_DIR}/ios-app/Sources/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png"

export DEVELOPER_DIR="/Applications/Xcode.app/Contents/Developer"

echo "[1/4] Compiling BE7000CafeMac (Release)..."
cd "${SCRIPT_DIR}"
swift build -c release

BIN_PATH="$(swift build -c release --show-bin-path)/BE7000CafeMac"

echo "[2/4] Packaging ${APP_NAME}..."
rm -rf "${APP_BUNDLE}"
mkdir -p "${APP_BUNDLE}/Contents/MacOS" "${APP_BUNDLE}/Contents/Resources"
cp "${BIN_PATH}" "${APP_BUNDLE}/Contents/MacOS/BE7000CafeMac"
chmod +x "${APP_BUNDLE}/Contents/MacOS/BE7000CafeMac"

# Generate macOS .icns icon from Cafe Sữa 1024px PNG
if [ -f "${ICON_SRC}" ]; then
  ICONSET="/tmp/BE7000Cafe.iconset"
  rm -rf "${ICONSET}"
  mkdir -p "${ICONSET}"
  for sz in 16 32 128 256 512; do
    sips -z "$sz" "$sz" "${ICON_SRC}" --out "${ICONSET}/icon_${sz}x${sz}.png" >/dev/null
    sz2=$((sz * 2))
    sips -z "$sz2" "$sz2" "${ICON_SRC}" --out "${ICONSET}/icon_${sz}x${sz}@2x.png" >/dev/null
  done
  iconutil -c icns "${ICONSET}" -o "${APP_BUNDLE}/Contents/Resources/AppIcon.icns"
  rm -rf "${ICONSET}"
fi

cat > "${APP_BUNDLE}/Contents/Info.plist" <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key>
  <string>BE7000 Cafe</string>
  <key>CFBundleDisplayName</key>
  <string>BE7000 Cafe</string>
  <key>CFBundleIdentifier</key>
  <string>com.phibui.BE7000CafeMac</string>
  <key>CFBundleVersion</key>
  <string>3.3.0</string>
  <key>CFBundleShortVersionString</key>
  <string>3.3.0</string>
  <key>CFBundleExecutable</key>
  <string>BE7000CafeMac</string>
  <key>CFBundlePackageType</key>
  <string>APPL</string>
  <key>CFBundleIconFile</key>
  <string>AppIcon</string>
  <key>LSMinimumSystemVersion</key>
  <string>13.0</string>
  <key>NSHighResolutionCapable</key>
  <true/>
  <key>NSAppTransportSecurity</key>
  <dict>
    <key>NSAllowsArbitraryLoads</key>
    <true/>
  </dict>
</dict>
</plist>
EOF

echo "[3/4] Code signing ${APP_NAME}..."
codesign --force --deep --sign - "${APP_BUNDLE}"

echo "[4/4] Installing into /Applications/${APP_NAME}..."
rm -rf "/Applications/${APP_NAME}" 2>/dev/null || true
cp -R "${APP_BUNDLE}" "/Applications/${APP_NAME}" 2>/dev/null || true

echo "MAC_APP_BUILT: ${APP_BUNDLE}"
