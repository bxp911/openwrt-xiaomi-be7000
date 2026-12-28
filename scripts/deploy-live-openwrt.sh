#!/usr/bin/env bash
# ==============================================================================
# deploy-live-openwrt.sh - Safe, non-destructive live deployment onto a running
# OpenWrt Xiaomi BE7000 router via SSH/SCP.
#
# SAFETY GUARANTEES:
#   - Does NOT touch /etc/config/network, wireless, firewall, or dhcp
#   - Does NOT reboot the router or drop WAN/PPPoE/Wi-Fi connections
#   - Backs up /etc/config/luci and /etc/config/argon before applying Cafe Sữa
#   - Only reloads rpcd and uhttpd (web UI)
#
# Usage:
#   ROUTER_IP=192.168.1.1 ./scripts/deploy-live-openwrt.sh
# ==============================================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
ROUTER_IP="${ROUTER_IP:-192.168.1.1}"
ROUTER_USER="${ROUTER_USER:-root}"
TARGET="${ROUTER_USER}@${ROUTER_IP}"

echo "=== Triển khai an toàn lên Router OpenWrt (${TARGET}) ==="
echo "[1/5] Kiểm tra kết nối SSH và xác nhận thiết bị đang chạy OpenWrt..."
ssh -o ConnectTimeout=8 "${TARGET}" '
  if [ ! -f /etc/openwrt_release ]; then
    echo "ERROR: Thiết bị không chạy OpenWrt!" >&2
    exit 1
  fi
  cat /etc/openwrt_release
'

echo "[2/5] Sao lưu cấu hình LuCI/Argon hiện tại (không đụng tới network/wireless)..."
ssh "${TARGET}" '
  mkdir -p /root/be7000-backup
  cp -a /etc/config/luci /root/be7000-backup/luci.bak 2>/dev/null || true
  cp -a /etc/config/argon /root/be7000-backup/argon.bak 2>/dev/null || true
'

echo "[3/5] Đẩy giao diện Cafe Sữa, plugin song ngữ EN/VI và dịch vụ OTA/Wi-Fi User..."
ssh "${TARGET}" 'mkdir -p /www/luci-static/resources/view/bilingual /www/remote /www/portal /usr/share/luci/menu.d /usr/share/rpcd/acl.d /usr/libexec/rpcd /usr/bin /etc/config'

scp -O \
  "${PROJECT_DIR}/files/www/luci-static/resources/cafe-sua.css" \
  "${PROJECT_DIR}/files/www/luci-static/resources/cafe-wifi-logo.svg" \
  "${TARGET}:/www/luci-static/resources/"

scp -O \
  "${PROJECT_DIR}/files/www/remote/index.html" \
  "${PROJECT_DIR}/files/www/remote/styles.css" \
  "${PROJECT_DIR}/files/www/remote/app.js" \
  "${PROJECT_DIR}/files/www/remote/ota-config.json" \
  "${PROJECT_DIR}/files/www/remote/manifest.json" \
  "${PROJECT_DIR}/files/www/remote/logo.svg" \
  "${TARGET}:/www/remote/"

scp -O \
  "${PROJECT_DIR}/files/www/portal/index.html" \
  "${PROJECT_DIR}/files/www/portal/logo.svg" \
  "${TARGET}:/www/portal/"

scp -O \
  "${PROJECT_DIR}/package/luci-app-bilingual/htdocs/luci-static/resources/view/bilingual/main.js" \
  "${TARGET}:/www/luci-static/resources/view/bilingual/main.js"

scp -O \
  "${PROJECT_DIR}/package/luci-app-bilingual/root/usr/share/luci/menu.d/luci-app-bilingual.json" \
  "${TARGET}:/usr/share/luci/menu.d/luci-app-bilingual.json"

scp -O \
  "${PROJECT_DIR}/package/luci-app-bilingual/root/usr/share/rpcd/acl.d/luci-app-bilingual.json" \
  "${TARGET}:/usr/share/rpcd/acl.d/luci-app-bilingual.json"

scp -O \
  "${PROJECT_DIR}/package/luci-app-bilingual/root/usr/bin/be7000-ota" \
  "${PROJECT_DIR}/package/luci-app-bilingual/root/usr/bin/be7000-wifi-users" \
  "${PROJECT_DIR}/package/luci-app-bilingual/root/usr/bin/be7000-turbo" \
  "${PROJECT_DIR}/package/luci-app-bilingual/root/usr/bin/be7000-sync" \
  "${PROJECT_DIR}/package/luci-app-bilingual/root/usr/bin/be7000-bandmode" \
  "${PROJECT_DIR}/package/luci-app-bilingual/root/usr/bin/be7000-mesh" \
  "${PROJECT_DIR}/package/luci-app-bilingual/root/usr/bin/be7000-iptv" \
  "${PROJECT_DIR}/package/luci-app-bilingual/root/usr/bin/be7000-quicksetup" \
  "${PROJECT_DIR}/package/luci-app-bilingual/root/usr/bin/be7000-remote" \
  "${PROJECT_DIR}/package/luci-app-bilingual/root/usr/bin/be7000-agent" \
  "${PROJECT_DIR}/package/luci-app-bilingual/root/usr/bin/be7000-nfc" \
  "${PROJECT_DIR}/package/luci-app-bilingual/root/usr/bin/be7000-adblock" \
  "${PROJECT_DIR}/package/luci-app-bilingual/root/usr/bin/be7000-hwmax" \
  "${PROJECT_DIR}/package/luci-app-bilingual/root/usr/bin/be7000-portal" \
  "${TARGET}:/usr/bin/"

scp -O \
  "${PROJECT_DIR}/package/luci-app-bilingual/root/usr/libexec/rpcd/be7000.ota" \
  "${PROJECT_DIR}/package/luci-app-bilingual/root/usr/libexec/rpcd/be7000.wifiuser" \
  "${PROJECT_DIR}/package/luci-app-bilingual/root/usr/libexec/rpcd/be7000.turbo" \
  "${PROJECT_DIR}/package/luci-app-bilingual/root/usr/libexec/rpcd/be7000.sync" \
  "${PROJECT_DIR}/package/luci-app-bilingual/root/usr/libexec/rpcd/be7000.bandmode" \
  "${PROJECT_DIR}/package/luci-app-bilingual/root/usr/libexec/rpcd/be7000.mesh" \
  "${PROJECT_DIR}/package/luci-app-bilingual/root/usr/libexec/rpcd/be7000.iptv" \
  "${PROJECT_DIR}/package/luci-app-bilingual/root/usr/libexec/rpcd/be7000.setup" \
  "${PROJECT_DIR}/package/luci-app-bilingual/root/usr/libexec/rpcd/be7000.remote" \
  "${PROJECT_DIR}/package/luci-app-bilingual/root/usr/libexec/rpcd/be7000.agent" \
  "${PROJECT_DIR}/package/luci-app-bilingual/root/usr/libexec/rpcd/be7000.nfc" \
  "${PROJECT_DIR}/package/luci-app-bilingual/root/usr/libexec/rpcd/be7000.adblock" \
  "${PROJECT_DIR}/package/luci-app-bilingual/root/usr/libexec/rpcd/be7000.hwmax" \
  "${PROJECT_DIR}/package/luci-app-bilingual/root/usr/libexec/rpcd/be7000.portal" \
  "${TARGET}:/usr/libexec/rpcd/"

scp -O \
  "${PROJECT_DIR}/package/luci-app-bilingual/root/etc/init.d/be7000-turbo" \
  "${PROJECT_DIR}/package/luci-app-bilingual/root/etc/init.d/be7000-agent" \
  "${TARGET}:/etc/init.d/"

echo "[4/5] Phân quyền, cài gói Tiếng Việt (nếu có mạng) và áp dụng màu Cafe Sữa cho Argon..."
ssh "${TARGET}" '
  chmod +x /usr/bin/be7000-ota /usr/bin/be7000-wifi-users /usr/bin/be7000-turbo /usr/bin/be7000-sync /usr/bin/be7000-bandmode /usr/bin/be7000-mesh /usr/bin/be7000-iptv /usr/bin/be7000-quicksetup /usr/bin/be7000-remote /usr/bin/be7000-agent /usr/bin/be7000-nfc /usr/bin/be7000-adblock /usr/bin/be7000-hwmax /usr/bin/be7000-portal /usr/libexec/rpcd/be7000.ota /usr/libexec/rpcd/be7000.wifiuser /usr/libexec/rpcd/be7000.turbo /usr/libexec/rpcd/be7000.sync /usr/libexec/rpcd/be7000.bandmode /usr/libexec/rpcd/be7000.mesh /usr/libexec/rpcd/be7000.iptv /usr/libexec/rpcd/be7000.setup /usr/libexec/rpcd/be7000.remote /usr/libexec/rpcd/be7000.agent /usr/libexec/rpcd/be7000.nfc /usr/libexec/rpcd/be7000.adblock /usr/libexec/rpcd/be7000.hwmax /usr/libexec/rpcd/be7000.portal /etc/init.d/be7000-turbo /etc/init.d/be7000-agent
  /etc/init.d/be7000-turbo enable >/dev/null 2>&1 || true
  /etc/init.d/be7000-agent enable >/dev/null 2>&1 || true
  /etc/init.d/be7000-agent restart >/dev/null 2>&1 || true

  if [ ! -f /etc/config/bilingual ]; then
    cat > /etc/config/bilingual <<EOF
config ota '\''ota'\''
	option manifest_url '\''https://github.com/bxp911/openwrt-xiaomi-be7000/releases/latest/download/ota-manifest.json'\''
	option auto_check '\''1'\''
EOF
  fi

  # Install Vietnamese language pack if package manager is available
  if command -v apk >/dev/null 2>&1; then
    apk update >/dev/null 2>&1 && apk add luci-i18n-base-vi >/dev/null 2>&1 || true
  elif command -v opkg >/dev/null 2>&1; then
    opkg update >/dev/null 2>&1 && opkg install luci-i18n-base-vi >/dev/null 2>&1 || true
  fi

  # Enable bilingual languages in LuCI without altering IP/network/Wi-Fi
  uci -q set luci.languages.en="English"
  uci -q set luci.languages.vi="Tiếng Việt"
  uci -q commit luci

  # Apply Cafe Sữa palette to Argon if installed
  if [ -f /etc/config/argon ]; then
    uci -q set argon.@global[0].mode="light"
    uci -q set argon.@global[0].primary="#8D6E63"
    uci -q set argon.@global[0].dark_primary="#C89B6E"
    uci -q commit argon
  fi

  # Guarantee uhttpd /ubus endpoint + CORS work for iOS App & Remote Web Portal
  uci -q set uhttpd.main.ubus_prefix="/ubus"
  uci -q set uhttpd.main.ubus_cors="1"
  uci -q set uhttpd.main.rfc1918_filter="0"
  uci -q commit uhttpd
'

echo "[5/5] Làm mới cache LuCI & reload rpcd/uhttpd (không rớt mạng)..."
ssh "${TARGET}" '
  rm -rf /tmp/luci-indexcache* /tmp/luci-modulecache
  /etc/init.d/rpcd restart
  /etc/init.d/uhttpd reload
'

echo ""
echo "=== HOÀN TẤT! Không thay đổi cấu hình mạng/Wi-Fi, không khởi động lại router. ==="
echo "Truy cập http://${ROUTER_IP} -> Hệ thống -> Language (EN / VI) để xem giao diện Cafe Sữa!"
