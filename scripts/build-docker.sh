#!/usr/bin/env bash
# ==============================================================================
# build-docker.sh - Build Xiaomi BE7000 OpenWrt locally inside a Linux Docker
# container (recommended on macOS / Windows where filesystems are case-insensitive).
# ==============================================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"

OPENWRT_REPO="${OPENWRT_REPO:-https://github.com/Quarx2k/OpenWRT-BE7000.git}"
OPENWRT_BRANCH="${OPENWRT_BRANCH:-be7000-snapshot}"
LAN_IP="${LAN_IP:-192.168.1.1}"
ENABLE_PROXY_FEEDS="${ENABLE_PROXY_FEEDS:-false}"
VOLUME_NAME="openwrt-be7000-build"

echo "=== Xiaomi BE7000 OpenWrt Docker Builder ==="
echo "Source Repo : ${OPENWRT_REPO} (${OPENWRT_BRANCH})"
echo "Default IP  : ${LAN_IP}"
echo "Proxy Feeds : ${ENABLE_PROXY_FEEDS}"
echo ""

# Create a case-sensitive Linux Docker volume for OpenWrt source & build artifacts
docker volume create "${VOLUME_NAME}" >/dev/null

docker run --rm -it \
  -v "${PROJECT_DIR}:/workspace:ro" \
  -v "${PROJECT_DIR}/output:/output" \
  -v "${VOLUME_NAME}:/build" \
  -e OPENWRT_REPO="${OPENWRT_REPO}" \
  -e OPENWRT_BRANCH="${OPENWRT_BRANCH}" \
  -e LAN_IP="${LAN_IP}" \
  -e ENABLE_PROXY_FEEDS="${ENABLE_PROXY_FEEDS}" \
  ubuntu:24.04 bash -c '
    set -euo pipefail
    export DEBIAN_FRONTEND=noninteractive
    apt-get update
    apt-get install -y build-essential clang flex bison g++ gawk gcc-multilib g++-multilib \
      gettext git libncurses5-dev libssl-dev python3-setuptools python3-dev rsync unzip \
      zlib1g-dev file wget swig libelf-dev patchelf ccache sudo

    # OpenWrt should not be compiled as root
    useradd -m -s /bin/bash builder || true
    chown -R builder:builder /build /output

    su - builder -c "
      set -euo pipefail
      cd /build
      if [ ! -d openwrt/.git ]; then
        git clone --depth=1 --branch \"${OPENWRT_BRANCH}\" \"${OPENWRT_REPO}\" openwrt
      else
        cd openwrt && git pull --ff-only && cd ..
      fi
      cd openwrt
      bash /workspace/scripts/diy-part1.sh
      ./scripts/feeds update -a
      ./scripts/feeds install -a
      cp /workspace/configs/xiaomi_be7000.config .config
      ENABLE_PROXY_FEEDS=\"${ENABLE_PROXY_FEEDS}\" LAN_IP=\"${LAN_IP}\" bash /workspace/scripts/diy-part2.sh /workspace
      make defconfig
      make download -j8
      make -j\$(nproc) || make -j1 V=s
      cp -v bin/targets/*/*/*xiaomi_be7000* /output/ || true
      cp -v bin/targets/*/*/sha256sums /output/ || true
    "
  '

echo ""
echo "Build complete! Check ${PROJECT_DIR}/output/ for factory.ubi and sysupgrade.bin."
