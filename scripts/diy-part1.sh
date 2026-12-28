#!/usr/bin/env bash
# ==============================================================================
# diy-part1.sh - Runs BEFORE `./scripts/feeds update -a`
# Adds extra third-party package feeds (Argon theme, optional proxy/VPN feeds).
# ==============================================================================
set -euo pipefail

echo "[diy-part1] Configuring additional feeds..."

# Argon modern LuCI theme & config app
if ! grep -q "luci-theme-argon" feeds.conf.default; then
  echo "src-git argon https://github.com/jerrykuku/luci-theme-argon.git;master" >> feeds.conf.default
  echo "src-git argon_config https://github.com/jerrykuku/luci-app-argon-config.git;master" >> feeds.conf.default
fi

# Optional: Passwall & OpenClash (enable by setting ENABLE_PROXY_FEEDS=true)
if [ "${ENABLE_PROXY_FEEDS:-false}" = "true" ]; then
  echo "[diy-part1] Enabling Passwall and OpenClash feeds..."
  grep -q "passwall_packages" feeds.conf.default || \
    echo "src-git passwall_packages https://github.com/xiaorouji/openwrt-passwall-packages.git;main" >> feeds.conf.default
  grep -q "passwall" feeds.conf.default || \
    echo "src-git passwall https://github.com/xiaorouji/openwrt-passwall.git;main" >> feeds.conf.default
  grep -q "openclash" feeds.conf.default || \
    echo "src-git openclash https://github.com/vernesong/OpenClash.git;master" >> feeds.conf.default
fi

echo "[diy-part1] Done."
