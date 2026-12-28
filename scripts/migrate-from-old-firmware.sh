#!/usr/bin/env bash
# ==============================================================================
# migrate-from-old-firmware.sh - Full Setup Migration (Xiaomi MiWiFi / Old OpenWrt
# -> New Xiaomi BE7000 OpenWrt)
#
# Safely migrates WITHOUT carrying over incompatible hardware/switch configs:
#   1. WAN Connection (PPPoE username/password, static IP, DHCP, MAC clone, DNS)
#   2. LAN IP & Subnet (e.g. 192.168.31.1 or 192.168.1.1)
#   3. Wi-Fi 2.4GHz & 5GHz (SSID, password, split/merged mode)
#   4. Static DHCP Leases (preserves all old device fixed IPs & hostnames)
#   5. Firewall Port Forwarding rules (redirects)
#
# Usage:
#   Step 1 (Extract from OLD router/firmware via SSH):
#     ./scripts/migrate-from-old-firmware.sh extract 192.168.31.1
#
#   Step 2 (Apply onto NEW BE7000 OpenWrt via SSH):
#     ./scripts/migrate-from-old-firmware.sh apply 192.168.1.1
# ==============================================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
BUNDLE_DIR="${PROJECT_DIR}/migration-bundle"
RAW_DIR="${BUNDLE_DIR}/raw-backup"
APPLY_SCRIPT="${BUNDLE_DIR}/apply-migration.sh"

ACTION="${1:-}"
ROUTER_IP="${2:-192.168.31.1}"
ROUTER_USER="${ROUTER_USER:-root}"
TARGET="${ROUTER_USER}@${ROUTER_IP}"

usage() {
  echo "Cách dùng:"
  echo "  1) Trích xuất toàn bộ cấu hình từ Firmware cũ (MiWiFi hoặc OpenWrt cũ):"
  echo "     $0 extract <IP_ROUTER_CU>    (VD: $0 extract 192.168.31.1)"
  echo ""
  echo "  2) Đồng bộ toàn bộ cấu hình đã trích xuất sang BE7000 OpenWrt mới:"
  echo "     $0 apply <IP_OPENWRT_MOI>    (VD: $0 apply 192.168.1.1)"
  exit 1
}

do_extract() {
  echo "=== [BƯỚC 1] Trích xuất toàn bộ cấu hình từ Firmware cũ (${TARGET}) ==="
  mkdir -p "${RAW_DIR}"

  # 1. Backup raw UCI config files from old router (works on both Xiaomi MiWiFi & OpenWrt)
  echo "[1/3] Đang sao lưu file cấu hình gốc từ router cũ..."
  for cfg in network wireless dhcp firewall system ddns; do
    scp -O -o ConnectTimeout=8 "${TARGET}:/etc/config/${cfg}" "${RAW_DIR}/${cfg}" 2>/dev/null || true
  done

  # Also snapshot active DHCP leases so current devices get pinned to their old IPs
  ssh -o ConnectTimeout=8 "${TARGET}" 'cat /tmp/dhcp.leases 2>/dev/null || true' > "${RAW_DIR}/dhcp.leases"

  # 2. Extract clean, hardware-independent values directly from UCI on the old router
  echo "[2/3] Đang phân tích WAN/PPPoE, LAN, Wi-Fi 2.4G/5G, IP tĩnh và Port Forward..."
  ssh "${TARGET}" '
    echo "#!/bin/sh"
    echo "# Auto-generated BE7000 OpenWrt Migration Script"
    echo "set -e"
    echo ""

    # --- WAN / PPPoE ---
    WAN_PROTO="$(uci -q get network.wan.proto || echo dhcp)"
    WAN_USER="$(uci -q get network.wan.username || true)"
    WAN_PASS="$(uci -q get network.wan.password || true)"
    WAN_IP="$(uci -q get network.wan.ipaddr || true)"
    WAN_MASK="$(uci -q get network.wan.netmask || true)"
    WAN_GW="$(uci -q get network.wan.gateway || true)"
    WAN_DNS="$(uci -q get network.wan.dns || true)"

    echo "# 1. WAN / PPPoE Configuration"
    echo "uci -q set network.wan.proto=\"${WAN_PROTO}\""
    [ -n "$WAN_USER" ] && echo "uci -q set network.wan.username=\"${WAN_USER}\""
    [ -n "$WAN_PASS" ] && echo "uci -q set network.wan.password=\"${WAN_PASS}\""
    [ -n "$WAN_IP" ]   && echo "uci -q set network.wan.ipaddr=\"${WAN_IP}\""
    [ -n "$WAN_MASK" ] && echo "uci -q set network.wan.netmask=\"${WAN_MASK}\""
    [ -n "$WAN_GW" ]   && echo "uci -q set network.wan.gateway=\"${WAN_GW}\""
    [ -n "$WAN_DNS" ]  && echo "uci -q set network.wan.dns=\"${WAN_DNS}\""

    # --- LAN IP ---
    LAN_IP="$(uci -q get network.lan.ipaddr || echo 192.168.1.1)"
    LAN_MASK="$(uci -q get network.lan.netmask || echo 255.255.255.0)"
    echo ""
    echo "# 2. LAN IP & Subnet"
    echo "uci -q set network.lan.ipaddr=\"${LAN_IP}\""
    echo "uci -q set network.lan.netmask=\"${LAN_MASK}\""
    echo "uci -q commit network"

    # --- Wi-Fi 2.4G & 5G ---
    SSID_2G="" ; PASS_2G="" ; SSID_5G="" ; PASS_5G=""
    for sec in $(uci -q show wireless | awk -F"[.=]" "/=wifi-iface$/ {print \$2}"); do
      mode="$(uci -q get wireless.${sec}.mode || echo ap)"
      [ "$mode" != "ap" ] && continue
      dev="$(uci -q get wireless.${sec}.device || true)"
      ssid="$(uci -q get wireless.${sec}.ssid || true)"
      key="$(uci -q get wireless.${sec}.key || true)"
      [ -z "$ssid" ] && continue
      band="$(uci -q get wireless.${dev}.band || true)"
      if [ "$band" = "5g" ] || echo "$dev $sec" | grep -qiE "5g|wifi1|wl0"; then
        [ -z "$SSID_5G" ] && { SSID_5G="$ssid"; PASS_5G="$key"; }
      else
        [ -z "$SSID_2G" ] && { SSID_2G="$ssid"; PASS_2G="$key"; }
      fi
    done

    echo ""
    echo "# 3. Wi-Fi 2.4GHz & 5GHz Credentials"
    echo "for sec in \$(uci -q show wireless | awk -F\"[.=\"'\''\"]\" \"/=wifi-iface$/ {print \\\$2}\"); do"
    echo "  dev=\$(uci -q get wireless.\${sec}.device || true)"
    echo "  band=\$(uci -q get wireless.\${dev}.band || echo 2g)"
    echo "  if [ \"\$band\" = \"5g\" ] && [ -n \"${SSID_5G}\" ]; then"
    echo "    uci -q set wireless.\${sec}.ssid=\"${SSID_5G}\""
    echo "    [ -n \"${PASS_5G}\" ] && uci -q set wireless.\${sec}.key=\"${PASS_5G}\" && uci -q set wireless.\${sec}.encryption=\"sae-mixed\""
    echo "    uci -q set wireless.\${sec}.disabled=\"0\""
    echo "  elif [ -n \"${SSID_2G}\" ]; then"
    echo "    uci -q set wireless.\${sec}.ssid=\"${SSID_2G}\""
    echo "    [ -n \"${PASS_2G}\" ] && uci -q set wireless.\${sec}.key=\"${PASS_2G}\" && uci -q set wireless.\${sec}.encryption=\"psk2+ccmp\""
    echo "    uci -q set wireless.\${sec}.disabled=\"0\""
    echo "  fi"
    echo "done"
    echo "uci -q commit wireless"

    # --- Static DHCP Leases (Existing + Active Devices) ---
    echo ""
    echo "# 4. Static DHCP Leases (Preserve Old Device IPs)"
    for sec in $(uci -q show dhcp | awk -F"[.=]" "/=host$/ {print \$2}"); do
      hname="$(uci -q get dhcp.${sec}.name || echo device)"
      hmac="$(uci -q get dhcp.${sec}.mac || true)"
      hip="$(uci -q get dhcp.${sec}.ip || true)"
      [ -z "$hmac" ] || [ -z "$hip" ] && continue
      echo "s=\$(uci add dhcp host); uci -q set dhcp.\${s}.name=\"${hname}\"; uci -q set dhcp.\${s}.mac=\"${hmac}\"; uci -q set dhcp.\${s}.ip=\"${hip}\""
    done
    if [ -f /tmp/dhcp.leases ]; then
      while read -r _ mac ip host _; do
        [ -z "$mac" ] || [ -z "$ip" ] && continue
        [ "$host" = "*" ] && host="device-${ip##*.}"
        echo "# Active lease snapshot: ${host} (${mac} -> ${ip})"
        echo "s=\$(uci add dhcp host); uci -q set dhcp.\${s}.name=\"${host}\"; uci -q set dhcp.\${s}.mac=\"${mac}\"; uci -q set dhcp.\${s}.ip=\"${ip}\""
      done < /tmp/dhcp.leases
    fi
    echo "uci -q commit dhcp"

    # --- Firewall Port Forwarding ---
    echo ""
    echo "# 5. Port Forwarding Rules"
    for sec in $(uci -q show firewall | awk -F"[.=]" "/=redirect$/ {print \$2}"); do
      rname="$(uci -q get firewall.${sec}.name || echo rule)"
      rproto="$(uci -q get firewall.${sec}.proto || echo tcpudp)"
      rsrc="$(uci -q get firewall.${sec}.src_dport || true)"
      rdest_ip="$(uci -q get firewall.${sec}.dest_ip || true)"
      rdest_port="$(uci -q get firewall.${sec}.dest_port || echo "$rsrc")"
      [ -z "$rsrc" ] || [ -z "$rdest_ip" ] && continue
      echo "r=\$(uci add firewall redirect); uci -q set firewall.\${r}.name=\"${rname}\"; uci -q set firewall.\${r}.src=\"wan\"; uci -q set firewall.\${r}.dest=\"lan\"; uci -q set firewall.\${r}.proto=\"${rproto}\"; uci -q set firewall.\${r}.src_dport=\"${rsrc}\"; uci -q set firewall.\${r}.dest_ip=\"${rdest_ip}\"; uci -q set firewall.\${r}.dest_port=\"${rdest_port}\"; uci -q set firewall.\${r}.target=\"DNAT\""
    done
    echo "uci -q commit firewall"

    echo ""
    echo "echo \"[OK] Da dong bo xong toan bo cau hinh! Dang tai lai mang...\""
    echo "/etc/init.d/network reload"
    echo "/etc/init.d/dnsmasq restart"
    echo "/etc/init.d/firewall reload"
  ' > "${APPLY_SCRIPT}"

  chmod +x "${APPLY_SCRIPT}"
  echo "[3/3] Hoàn tất! Bản sao lưu và script chuyển đổi đã lưu tại:"
  echo "  - Thư mục sao lưu gốc : ${RAW_DIR}"
  echo "  - Script áp dụng mới  : ${APPLY_SCRIPT}"
  echo ""
  echo "Khi BE7000 đã chạy OpenWrt mới, chạy bước 2 để đồng bộ toàn bộ:"
  echo "  $0 apply 192.168.1.1"
}

do_apply() {
  if [ ! -f "${APPLY_SCRIPT}" ]; then
    echo "[LỖI] Chưa tìm thấy ${APPLY_SCRIPT}. Hãy chạy '$0 extract <IP_ROUTER_CU>' trước!" >&2
    exit 1
  fi

  echo "=== [BƯỚC 2] Đồng bộ toàn bộ cấu hình cũ sang OpenWrt BE7000 (${TARGET}) ==="
  scp -O "${APPLY_SCRIPT}" "${TARGET}:/tmp/apply-migration.sh"
  ssh "${TARGET}" 'chmod +x /tmp/apply-migration.sh && /tmp/apply-migration.sh && rm -f /tmp/apply-migration.sh'
  echo "=== HOÀN TẤT! Toàn bộ WAN/PPPoE, Wi-Fi, IP LAN, thiết bị IP tĩnh & Port Forward đã được đồng bộ! ==="
}

case "${ACTION}" in
  extract) do_extract ;;
  apply)   do_apply ;;
  *)       usage ;;
esac
