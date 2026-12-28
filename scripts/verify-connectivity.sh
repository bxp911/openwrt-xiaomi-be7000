#!/usr/bin/env bash
# ==============================================================================
# verify-connectivity.sh - Automated End-to-End Compatibility Verification
# Checks:
#   1. All 9 OpenWrt rpcd plugins (`be7000.*`) return valid JSON on `list`
#   2. All OpenWrt backend scripts pass POSIX `sh -n`
#   3. ACL JSON & LuCI menu JSON & Remote Web Portal HTML exist and are valid
#   4. Required ubus/rpcd packages are enabled in `configs/xiaomi_be7000.config`
# ==============================================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
RPCD_DIR="${PROJECT_DIR}/package/luci-app-bilingual/root/usr/libexec/rpcd"
BIN_DIR="${PROJECT_DIR}/package/luci-app-bilingual/root/usr/bin"

echo "=== 1. Kiểm tra 9 OpenWrt rpcd plugins (ubus contract JSON) ==="
for plugin in "${RPCD_DIR}"/be7000.*; do
  name="$(basename "$plugin")"
  [ -x "$plugin" ] || chmod +x "$plugin"
  sh -n "$plugin"
  json_out="$("$plugin" list)"
  printf '%s' "$json_out" | python3 -m json.tool >/dev/null
  echo "  [OK] ubus ${name} -> ${json_out}"
done

echo "=== 2. Kiểm tra toàn bộ script backend trong /usr/bin ==="
for script in "${BIN_DIR}"/be7000-*; do
  [ -x "$script" ] || chmod +x "$script"
  sh -n "$script"
  echo "  [OK] $(basename "$script")"
done

echo "=== 3. Kiểm tra ACL, Menu, LuCI JS và Remote Web Portal ==="
python3 -m json.tool "${PROJECT_DIR}/package/luci-app-bilingual/root/usr/share/rpcd/acl.d/luci-app-bilingual.json" >/dev/null
python3 -m json.tool "${PROJECT_DIR}/package/luci-app-bilingual/root/usr/share/luci/menu.d/luci-app-bilingual.json" >/dev/null
node --check "${PROJECT_DIR}/package/luci-app-bilingual/htdocs/luci-static/resources/view/bilingual/main.js"
[ -f "${PROJECT_DIR}/files/www/remote/index.html" ]
echo "  [OK] LuCI ACL, Menu, main.js, và /www/remote/index.html hợp lệ"

echo "=== 4. Kiểm tra các gói ubus/rpcd bắt buộc trong .config ==="
for pkg in uhttpd-mod-ubus rpcd rpcd-mod-luci rpcd-mod-uci luci-ssl cloudflared tailscale; do
  grep -q "^CONFIG_PACKAGE_${pkg}=y$" "${PROJECT_DIR}/configs/xiaomi_be7000.config"
  echo "  [OK] CONFIG_PACKAGE_${pkg}=y"
done

echo ""
echo "ALL_CONNECTIVITY_CHECKS_PASSED"
