# OpenWrt cho Xiaomi BE7000 — Bản Song Ngữ Anh / Việt (Full Features)

Bộ mã nguồn biên dịch firmware **OpenWrt** tùy biến chuyên biệt cho router **Xiaomi BE7000** (Qualcomm IPQ9554 — `qualcommbe/ipq95xx`), tích hợp sẵn giao diện **Song ngữ Tiếng Anh / Tiếng Việt**, plugin chuyển ngôn ngữ nhanh 1-click, giao diện **Argon** hiện đại và đầy đủ tính năng mạng, VPN, chống quảng cáo và NAS USB 3.0.

---

## 1. Phần cứng Xiaomi BE7000
| Thành phần | Thông số |
|---|---|
| **SoC** | Qualcomm IPQ9554 (Quad-core ARM Cortex-A73) |
| **RAM / Flash** | 1 GiB DDR4 / 128 MiB NAND (Dual-slot: `rootfs` & `rootfs_1`) |
| **Cổng mạng** | 4 × 2.5G Ethernet |
| **Wi-Fi** | Wi-Fi 7 (QCN5024 2.4GHz + QCN6224 5GHz/6GHz) |
| **USB** | 1 × USB 3.0 |

---

## 2. Tính năng đã tích hợp

### Giao diện Song ngữ Anh - Việt & Tông màu Cà Phê Sữa (Cafe Sữa Theme)
- **Bảng màu Cà Phê Sữa**: Espresso (`#3E2723`), Nâu rang (`#5D4037`), Cà phê sữa (`#8D6E63`), Kem Crema (`#C89B6E`) và nền Sữa ấm (`#FBF7F2`).
- Tự động cấu hình giao diện **Argon Theme** sang tông màu Cà Phê Sữa ngay từ lần khởi động đầu, hỗ trợ chuyển nhanh giữa **Cà Phê Sữa (Sáng)** và **Espresso (Tối)**.
- Tích hợp trọn bộ gói ngôn ngữ **Tiếng Việt (`vi`)** và **Tiếng Anh (`en`)** cho LuCI và toàn bộ các ứng dụng đi kèm.
- **Plugin tùy chỉnh `luci-app-bilingual`**: Thêm mục **System → Language (EN / VI)** (*Hệ thống → Ngôn ngữ & Giao diện (EN/VI)*) kèm dashboard phần cứng màu cà phê sữa, nút chuyển ngôn ngữ 1-click, đổi giao diện Sáng/Tối và thao tác nhanh (Khởi động lại Mạng, DNS, Router).
- Cấu hình sẵn múi giờ `Asia/Ho_Chi_Minh (ICT-7)`, máy chủ NTP Việt Nam và mã vùng Wi-Fi `VN`.

### Mạng & Hiệu năng 2.5G
- **Flow Offloading** (Software + Hardware) & FullCone NAT tối ưu tốc độ cổng 2.5G.
- **SQM QoS (CAKE)**: Chống lag/bufferbloat khi chơi game và gọi video.
- **Multi-WAN (`mwan3`)**: Gộp mạng / dự phòng nhiều đường truyền internet.
- **IPv6 Full**, PPPoE, UPnP, Wake-on-LAN (WOL), DDNS (hỗ trợ Cloudflare).

### Bảo mật & Chặn quảng cáo
- **AdGuard Home** & **Adblock**: Chặn quảng cáo và tracker toàn mạng LAN/Wi-Fi.
- **DNS-over-HTTPS (`https-dns-proxy`)**: Mã hóa truy vấn DNS.
- **BanIP**: Tự động chặn các dải IP độc hại/botnet.

### VPN & Mạng riêng ảo
- **WireGuard** (kèm `qrencode` tạo mã QR quét nhanh cho điện thoại).
- **Tailscale** & **ZeroTier** (tạo mạng LAN ảo xuyên NAT dễ dàng).
- **OpenVPN**.
- Tùy chọn bật thêm **Passwall** & **OpenClash** khi chạy build (`enable_proxy_feeds: true`).

### USB 3.0 NAS & Tải xuống (tận dụng 1GB RAM + USB 3.0)
- Hỗ trợ đọc/ghi ổ cứng **EXT4, NTFS (`ntfs3`), exFAT, FAT32** với **UAS** tốc độ cao và tự động mount.
- **Samba4**: Chia sẻ file mạng nội bộ.
- **Aria2 + AriaNg**: Tải file/torrent trực tiếp vào ổ cứng cắm trên router.
- **HD-Idle**: Tự động cho ổ cứng nghỉ khi không dùng.

### Giám sát & Quản trị
- **LuCI Statistics (Collectd)**: Biểu đồ CPU, RAM, nhiệt độ, băng thông, Wi-Fi.
- **NLBWMon**: Theo dõi lưu lượng theo từng thiết bị trong mạng.
- **TTYD**: Cửa sổ dòng lệnh (Web Terminal) ngay trên trình duyệt.
- Bộ công cụ CLI: `htop`, `iperf3`, `ethtool`, `tcpdump`, `curl`, `nano`, `sftp-server`.

---

## 3. Cách biên dịch Firmware (Build)

### Cách 1: Build tự động trên GitHub Actions (Khuyên dùng — không tốn tài nguyên máy)
1. Tạo một repository mới trên GitHub và push toàn bộ thư mục dự án này lên.
2. Vào tab **Actions** → chọn **Build OpenWrt for Xiaomi BE7000 (EN/VI)** → nhấn **Run workflow**.
3. Tùy chỉnh các thông số nếu cần:
   - `openwrt_repo` / `openwrt_branch`: Mặc định dùng nhánh cộng đồng BE7000 (`Quarx2k/OpenWRT-BE7000`), bạn có thể đổi sang repo OpenWrt/ImmortalWrt khác hỗ trợ `xiaomi_be7000`.
   - `lan_ip`: IP mặc định (mặc định `192.168.1.1`).
   - `enable_proxy_feeds`: Bật `true` nếu muốn tích hợp thêm Passwall & OpenClash.
   - `create_release`: Bật `true` để tự động đăng file firmware lên mục Releases.
4. Sau khi build xong (~45–90 phút), tải file trong mục **Artifacts** (gồm `factory.ubi` và `sysupgrade.bin`).

### Cách 2: Build trên máy cá nhân bằng Docker (macOS / Linux / Windows)
```bash
chmod +x scripts/build-docker.sh
./scripts/build-docker.sh
```
File firmware sau khi biên dịch sẽ nằm trong thư mục `output/`.

---

## 4. Hướng dẫn nạp Firmware an toàn (Dual-Slot) cho Xiaomi BE7000

> **Cảnh báo:** Nạp firmware cho router luôn có rủi ro mất bảo hành hoặc brick nếu thao tác sai phân vùng. Hãy luôn kiểm tra kỹ tên phân vùng MTD trên máy của bạn trước khi ghi!

Xiaomi BE7000 có 2 phân vùng hệ thống: `rootfs` (slot 0 — giữ nguyên firmware gốc Xiaomi để dự phòng) và `rootfs_1` (slot 1 — cài OpenWrt).

1. **Mở khóa SSH** trên firmware gốc Xiaomi (thường dùng công cụ `xmir-patcher`).
2. **Sao lưu phân vùng quan trọng** (`bdata`, `crash`, `nvram`, `ART`/`0:ART`) ra máy tính trước khi nạp.
3. **Kiểm tra phân vùng `rootfs_1`** qua SSH trên router:
   ```sh
   cat /proc/mtd
   ```
4. **Chép file `*-xiaomi_be7000-squashfs-factory.ubi`** vào `/tmp` trên router qua SCP và nạp vào `rootfs_1` (thay `mtdXX` bằng đúng phân vùng `rootfs_1` từ bước 3):
   ```sh
   ubiformat /dev/mtdXX -y -f /tmp/openwrt-qualcommbe-ipq95xx-xiaomi_be7000-squashfs-factory.ubi
   nvram set flag_boot_rootfs=1
   nvram set flag_last_success=1
   nvram set flag_boot_success=1
   nvram set flag_try_sys1_failed=0
   nvram set flag_try_sys2_failed=0
   nvram commit
   reboot
   ```
5. Sau khi khởi động lại, truy cập `http://192.168.1.1` (user `root`, không mật khẩu — hãy đặt mật khẩu ngay lần đầu đăng nhập).
6. Các lần cập nhật sau chỉ cần vào **Hệ thống → Sao lưu / Nạp Firmware** và nạp file `*-sysupgrade.bin`.

### Đồng bộ toàn bộ cấu hình từ Firmware cũ (MiWiFi / OpenWrt cũ) sang OpenWrt BE7000
Để không phải cấu hình lại PPPoE, Wi-Fi, IP tĩnh thiết bị hay Port Forward khi chuyển từ firmware cũ sang OpenWrt mới, chạy 2 bước:
```bash
# Bước 1: Trích xuất toàn bộ setup từ router/firmware cũ (khi vẫn đang chạy firmware cũ)
./scripts/migrate-from-old-firmware.sh extract 192.168.31.1

# Bước 2: Sau khi nạp OpenWrt mới, áp dụng toàn bộ setup sang BE7000 (an toàn, không xung đột phần cứng)
./scripts/migrate-from-old-firmware.sh apply 192.168.1.1
```

---

## 5. App iOS điều khiển Router — BE7000 Cafe (SwiftUI)

Thư mục `ios-app/` chứa mã nguồn đầy đủ của ứng dụng iOS (**SwiftUI, iOS 16+**) thiết kế đồng bộ theo tông màu **Cà Phê Sữa (Sáng / Espresso Tối)** và **song ngữ Anh – Việt**:
- **Kết nối trực tiếp OpenWrt qua `ubus` JSON-RPC 2.0** (`http://<router-ip>/ubus`) + tích hợp **Demo Mode** để xem thử giao diện ngay lập tức.
- **4 màn hình điều khiển**:
  1. **Tổng quan**: Trạng thái Online, Uptime, WAN IP, tải CPU IPQ9554, thanh RAM 1GB DDR4, nút thao tác nhanh (Restart Network/DNS, đồng bộ ngôn ngữ EN/VI lên Web LuCI, Reboot Router).
  2. **Wi-Fi 7**: Bật/tắt từng mạng Wi-Fi 2.4G / 5G / Khách và tạo **mã QR Wi-Fi** chia sẻ nhanh.
  3. **Thiết bị**: Xem danh sách thiết bị đang kết nối LAN/Wi-Fi, tìm kiếm theo tên/IP/MAC, gửi Wake-on-LAN.
  4. **Cài đặt & Dịch vụ**: Chuyển chế độ Cà Phê Sữa Sáng / Espresso Tối, đổi ngôn ngữ EN/VI, khởi động lại nhanh các dịch vụ (AdGuard Home, Tailscale, Samba4 NAS, SQM QoS, DNS).

### Cách cài lên iPhone & Cập nhật OTA không cần tải lại thủ công

#### Cách A: Tự động cài trực tiếp từ máy Mac sang iPhone (cần Xcode)
```bash
chmod +x scripts/install-iphone.sh
TEAM_ID=<APPLE_TEAM_ID> ./scripts/install-iphone.sh
```
Script sẽ tự tìm iPhone đang cắm cáp, tạo project Xcode, biên dịch, ký chứng chỉ và cài thẳng app **BE7000 Cafe** lên iPhone.

#### Cách B: Cài & tự động cập nhật OTA không cần Xcode (SideStore / AltStore — Khuyên dùng)
1. Push repo lên GitHub và chạy workflow **Build iOS App (.ipa) & Publish OTA** trong tab **Actions** (chạy trên máy Mac đám mây `macos-15`, không cần Xcode trên máy bạn).
2. Cài **SideStore** (hoặc AltStore) trên iPhone, sau đó thêm nguồn OTA:
   ```text
   https://github.com/<USER>/<REPO>/releases/latest/download/altstore-source.json
   ```
3. Mỗi khi bạn chạy lại workflow trên GitHub để ra bản mới, iPhone sẽ tự động báo có bản cập nhật ngay trong app (**Cài đặt → Cập nhật OTA**) và tự nâng cấp qua Wi-Fi mà không cần cắm cáp hay tải file thủ công!

#### Cập nhật OTA cho Firmware OpenWrt BE7000
- Mỗi lần chạy workflow **Build OpenWrt for Xiaomi BE7000 (EN/VI)** với `create_release: true`, GitHub Actions tự tạo `ota-manifest.json` kèm mã băm **SHA-256**.
- Trên **Web LuCI** (*Hệ thống → Ngôn ngữ & Giao diện → Check Firmware OTA*) hoặc ngay trên **App iPhone** (*Cài đặt → Cập nhật OTA*), nhấn **Cập nhật OTA** để router tự tải `sysupgrade.bin`, kiểm tra toàn vẹn SHA-256, giữ nguyên cấu hình và tự khởi động lại.

---

## 6. Cấu trúc dự án
```text
openwrt-xiaomi-be7000/
├── .github/workflows/build-be7000.yml   # GitHub Actions tự động build
├── configs/xiaomi_be7000.config         # File cấu hình gói OpenWrt đầy đủ
├── files/
│   ├── etc/banner                       # Banner SSH tùy chỉnh
│   ├── etc/uci-defaults/99-be7000-custom # Thiết lập mặc định (Argon Cafe Sữa, VN, EN/VI)
│   └── www/luci-static/resources/cafe-sua.css # CSS giao diện Cà Phê Sữa
├── package/luci-app-bilingual/          # Plugin LuCI song ngữ Anh/Việt & Dashboard Cafe Sữa
├── ios-app/                             # Ứng dụng iOS SwiftUI điều khiển BE7000
│   ├── project.yml                      # Cấu hình XcodeGen
│   └── Sources/                         # Theme, Localization, ubus Client & SwiftUI Views
├── scripts/                             # diy-part1.sh, diy-part2.sh, build-docker.sh
└── README.md
```
