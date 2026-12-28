#!/usr/bin/env bash
# ==============================================================================
# install-iphone.sh - Automatically build & install BE7000 Cafe onto a connected
# iPhone over USB/Wi-Fi using Xcode + devicectl.
# Usage:
#   TEAM_ID=YOUR_APPLE_TEAM_ID ./scripts/install-iphone.sh
# ==============================================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
IOS_DIR="$(cd "${SCRIPT_DIR}/../ios-app" && pwd)"

echo "=== BE7000 Cafe — Tự động cài đặt lên iPhone ==="

# 1. Verify full Xcode is installed and active
if ! xcodebuild -version >/dev/null 2>&1; then
  echo "[LỖI] Máy Mac chưa cài hoặc chưa kích hoạt Xcode đầy đủ."
  echo "  -> Cài Xcode từ App Store, sau đó chạy:"
  echo "     sudo xcode-select -s /Applications/Xcode.app/Contents/Developer"
  echo ""
  echo "  [MẸO KHÔNG CẦN XCODE]: Chạy workflow 'Build iOS App (.ipa) & Publish OTA' trên GitHub Actions"
  echo "  để lấy file BE7000Cafe.ipa và cài trực tiếp lên iPhone qua SideStore / AltStore!"
  exit 1
fi

# 2. Ensure XcodeGen is installed
if ! command -v xcodegen >/dev/null 2>&1; then
  echo "[INFO] Đang cài xcodegen bằng Homebrew..."
  brew install xcodegen
fi

# 3. Detect connected iPhone
echo "[INFO] Đang tìm iPhone đang kết nối..."
DEVICE_ID="$(xcrun devicectl list devices 2>/dev/null | awk '/iPhone/ && /connected/ {print $3; exit}' || true)"
if [ -z "${DEVICE_ID}" ]; then
  echo "[LỖI] Không tìm thấy iPhone nào đang kết nối."
  echo "  -> Cắm cáp iPhone vào máy Mac, mở khóa màn hình và nhấn 'Tin cậy máy tính này' (Trust)."
  echo "  -> Bật Chế độ Nhà phát triển (Developer Mode) trong Cài đặt -> Quyền riêng tư & Bảo mật."
  exit 1
fi
echo "[OK] Tìm thấy iPhone ID: ${DEVICE_ID}"

# 4. Generate Xcode project
cd "${IOS_DIR}"
xcodegen generate

# 5. Build & sign for connected iPhone
BUILD_ARGS=(
  -project BE7000Cafe.xcodeproj
  -scheme BE7000Cafe
  -configuration Release
  -destination "id=${DEVICE_ID}"
  -allowProvisioningUpdates
  -derivedDataPath "${IOS_DIR}/build"
)

if [ -n "${TEAM_ID:-}" ]; then
  BUILD_ARGS+=(DEVELOPMENT_TEAM="${TEAM_ID}")
fi

echo "[INFO] Đang biên dịch và ký ứng dụng BE7000 Cafe..."
xcodebuild "${BUILD_ARGS[@]}" build

APP_PATH="${IOS_DIR}/build/Build/Products/Release-iphoneos/BE7000Cafe.app"
if [ ! -d "${APP_PATH}" ]; then
  echo "[LỖI] Không tìm thấy file .app sau khi build."
  exit 1
fi

# 6. Install and launch on iPhone
echo "[INFO] Đang cài đặt BE7000 Cafe lên iPhone..."
xcrun devicectl device install app --device "${DEVICE_ID}" "${APP_PATH}"

echo "[OK] Cài đặt thành công! Mở app 'BE7000 Cafe' trên iPhone của bạn."
echo "     (Lần đầu dùng Apple ID miễn phí: vào Cài đặt -> Cài đặt chung -> Quản lý VPN & Thiết bị -> Tin cậy chứng chỉ)."
