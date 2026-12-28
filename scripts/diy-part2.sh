#!/usr/bin/env bash
# ==============================================================================
# diy-part2.sh - Runs AFTER `./scripts/feeds install -a`
# Applies Xiaomi BE7000 defaults, injects custom bilingual package & overlay.
# ==============================================================================
set -euo pipefail

REPO_ROOT="${1:-..}"
LAN_IP="${LAN_IP:-192.168.1.1}"
HOSTNAME="${HOSTNAME:-Xiaomi-BE7000}"

echo "[diy-part2] Applying customizations (LAN_IP=${LAN_IP}, HOSTNAME=${HOSTNAME})..."

# 1. Set default LAN IP in base-files config_generate
if [ -f package/base-files/files/bin/config_generate ]; then
  sed -i "s/192\.168\.1\.1/${LAN_IP}/g" package/base-files/files/bin/config_generate
  sed -i "s/hostname='OpenWrt'/hostname='${HOSTNAME}'/g" package/base-files/files/bin/config_generate
fi

# 2. Set default LuCI theme to Argon if available
if [ -f feeds/luci/collections/luci/Makefile ]; then
  sed -i 's/luci-theme-bootstrap/luci-theme-argon/g' feeds/luci/collections/luci/Makefile || true
fi

# 3. Copy custom bilingual EN/VI LuCI app package into openwrt/package/
if [ -d "${REPO_ROOT}/package/luci-app-bilingual" ]; then
  echo "[diy-part2] Installing custom package: luci-app-bilingual"
  rm -rf package/luci-app-bilingual
  cp -r "${REPO_ROOT}/package/luci-app-bilingual" package/luci-app-bilingual
fi

# 4. Copy rootfs overlay files (uci-defaults, custom banner, etc.)
if [ -d "${REPO_ROOT}/files" ]; then
  echo "[diy-part2] Copying rootfs overlay files/"
  mkdir -p files
  cp -a "${REPO_ROOT}/files/." files/
  chmod +x files/etc/uci-defaults/* 2>/dev/null || true
fi

# 4b. Stamp firmware version for OTA update checks
mkdir -p files/etc
echo "${FIRMWARE_VERSION:-be7000-$(date +%Y%m%d-%H%M)}" > files/etc/be7000-version
if [ -n "${GITHUB_REPOSITORY:-}" ] && [ -f package/luci-app-bilingual/root/etc/config/bilingual ]; then
  sed -i "s|OWNER/openwrt-xiaomi-be7000|${GITHUB_REPOSITORY}|g" package/luci-app-bilingual/root/etc/config/bilingual
fi

# 5. Append optional proxy packages if ENABLE_PROXY_FEEDS=true
if [ "${ENABLE_PROXY_FEEDS:-false}" = "true" ] && [ -f .config ]; then
  echo "[diy-part2] Adding Passwall & OpenClash to .config..."
  cat >> .config <<'EOF'
CONFIG_PACKAGE_luci-app-passwall=y
CONFIG_PACKAGE_luci-app-openclash=y
EOF
fi

echo "[diy-part2] Done."
