'use strict';

const state = {
  demo: true,
  baseUrl: '',
  sid: '00000000000000000000000000000000',
  rpcId: 1,
  lang: 'vi',
  theme: 'light',
  wifi: [
    { id: 'default_radio0', ssid: 'BE7000_Cafe_2.4G', band: '2.4 GHz (Legacy Compat)', enabled: true },
    { id: 'default_radio1', ssid: 'BE7000_Cafe_5G_WiFi7', band: '5 GHz • Wi-Fi 7', enabled: true },
    { id: 'guest_radio1', ssid: 'BE7000_Guest', band: '5 GHz • Guest', enabled: false }
  ],
  devices: [
    { name: 'iPhone-16-Pro-Max', ip: '192.168.1.102', mac: 'A4:83:E7:11:22:33' },
    { name: 'MacBook-Pro-M4', ip: '192.168.1.105', mac: 'DC:A6:32:44:55:66' },
    { name: 'Gaming-PC-2.5G', ip: '192.168.1.110', mac: '70:85:C2:77:88:99' },
    { name: 'Smart-TV-LivingRoom', ip: '192.168.1.124', mac: 'B8:27:EB:AA:BB:CC' }
  ],
  wifiUsers: [
    { username: 'phibui', down_mbps: 0, up_mbps: 0, max_devices: 10, enabled: 1, note: 'Chủ nhà • Max 2.5G' },
    { username: 'khach_vip', down_mbps: 200, up_mbps: 100, max_devices: 5, enabled: 1, note: 'Gói VIP • 802.1X' },
    { username: 'khach_cafe', down_mbps: 20, up_mbps: 10, max_devices: 2, enabled: 1, note: 'Khách vãng lai • QoS' }
  ]
};

function toast(msg) {
  const el = document.getElementById('toast');
  el.textContent = msg;
  el.classList.remove('hidden');
  clearTimeout(window._toastTimer);
  window._toastTimer = setTimeout(() => el.classList.add('hidden'), 2800);
}

function toggleTheme() {
  state.theme = state.theme === 'light' ? 'dark' : 'light';
  document.documentElement.setAttribute('data-theme', state.theme);
  document.getElementById('themeToggle').textContent = state.theme === 'light' ? 'Espresso' : 'Cafe Sữa';
}

function toggleTet() {
  const isOff = document.body.classList.toggle('tet-off');
  const btn = document.getElementById('tetToggle');
  if (btn) btn.textContent = isOff ? 'Tết: Tắt' : 'Tết: Bật';
  localStorage.setItem('be7000_tet_off', isOff ? '1' : '0');
}

function initTetPetals() {
  const layer = document.getElementById('tetPetals');
  if (!layer) return;
  if (localStorage.getItem('be7000_tet_off') === '1') {
    document.body.classList.add('tet-off');
    const btn = document.getElementById('tetToggle');
    if (btn) btn.textContent = 'Tết: Tắt';
  }
  const specs = [
    { left: 6,  dao: true,  size: 18, dur: 9.5,  del: 0.0 },
    { left: 18, dao: false, size: 16, dur: 11.2, del: 1.5 },
    { left: 32, dao: true,  size: 20, dur: 10.4, del: 3.0 },
    { left: 48, dao: false, size: 17, dur: 12.1, del: 0.9 },
    { left: 64, dao: true,  size: 19, dur: 9.9,  del: 2.4 },
    { left: 78, dao: false, size: 18, dur: 11.5, del: 4.1 },
    { left: 91, dao: true,  size: 16, dur: 10.8, del: 1.2 }
  ];
  layer.innerHTML = specs.map(s => {
    const c1 = s.dao ? '#F48FB1' : '#FFD54F';
    const c2 = s.dao ? '#EC407A' : '#FFB300';
    const c3 = s.dao ? '#FFF59D' : '#D84315';
    return `<svg class="tet-petal" style="left:${s.left}%;animation-duration:${s.dur}s;animation-delay:${s.del}s;" width="${s.size}" height="${s.size}" viewBox="0 0 64 64"><g transform="translate(32 32)"><ellipse rx="9" ry="15" cy="-14" fill="${c1}"/><ellipse rx="9" ry="15" cy="-14" fill="${c2}" transform="rotate(72)"/><ellipse rx="9" ry="15" cy="-14" fill="${c1}" transform="rotate(144)"/><ellipse rx="9" ry="15" cy="-14" fill="${c2}" transform="rotate(216)"/><ellipse rx="9" ry="15" cy="-14" fill="${c1}" transform="rotate(288)"/><circle r="6" fill="${c3}"/></g></svg>`;
  }).join('');
}

function toggleLang() {
  state.lang = state.lang === 'vi' ? 'en' : 'vi';
  document.getElementById('subTitle').textContent = state.lang === 'vi'
    ? 'Nền tảng Web điều khiển Router từ xa qua Internet (Cloudflare / Tailscale / DDNS)'
    : 'Remote Web Router Control Platform (Cloudflare / Tailscale / DDNS)';
  toast(state.lang === 'vi' ? 'Đã chuyển sang Tiếng Việt' : 'Switched to English');
}

function showTab(name, btn) {
  document.querySelectorAll('.tab-pane').forEach(p => p.classList.add('hidden'));
  document.querySelectorAll('.tab-btn').forEach(b => b.classList.remove('active'));
  document.getElementById('tab-' + name).classList.remove('hidden');
  if (btn) btn.classList.add('active');
}

async function ubus(obj, method, params = {}) {
  const endpoint = (state.baseUrl ? state.baseUrl.replace(/\/+$/, '') : '') + '/ubus';
  const res = await fetch(endpoint, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ jsonrpc: '2.0', id: ++state.rpcId, method: 'call', params: [state.sid, obj, method, params] })
  });
  const data = await res.json();
  if (!data.result || data.result[0] !== 0) {
    throw new Error('ubus error ' + (data.result ? data.result[0] : 'unknown'));
  }
  return data.result[1] || {};
}

async function connectLive() {
  const rawUrl = document.getElementById('routerUrl').value.trim();
  const user = document.getElementById('routerUser').value.trim() || 'root';
  const pass = document.getElementById('routerPass').value;
  state.baseUrl = rawUrl;
  state.demo = false;

  try {
    const r = await ubus('session', 'login', { username: user, password: pass });
    state.sid = r.ubus_rpc_session;
    localStorage.setItem('be7000_remote_url', rawUrl);
    openPortal(rawUrl ? 'Remote Online' : 'Local Web');
    await refreshAll();
    toast('Đã kết nối thành công tới Xiaomi BE7000!');
  } catch (err) {
    toast('Không thể kết nối: ' + err.message);
  }
}

function enterDemo() {
  state.demo = true;
  openPortal('Demo Mode');
  renderWifi();
  renderWifiUsers();
  renderDevices();
  addBotMessage('Xin chào! Tôi là BE7000 Cafe Agent trên nền tảng Web. Hãy bấm lệnh nhanh hoặc gõ yêu cầu để điều khiển router từ xa!');
}

function openPortal(badgeText) {
  document.getElementById('loginView').classList.add('hidden');
  document.getElementById('portalView').classList.remove('hidden');
  document.getElementById('logoutBtn').classList.remove('hidden');
  document.getElementById('routeBadge').textContent = badgeText;
  const luciHref = (state.baseUrl ? state.baseUrl.replace(/\/+$/, '') : '') + '/cgi-bin/luci';
  document.getElementById('luciLink').href = luciHref;
}

function logout() {
  state.sid = '00000000000000000000000000000000';
  document.getElementById('portalView').classList.add('hidden');
  document.getElementById('loginView').classList.remove('hidden');
  document.getElementById('logoutBtn').classList.add('hidden');
}

async function refreshAll() {
  if (state.demo) {
    renderWifi();
    renderWifiUsers();
    renderDevices();
    toast('Demo: Đã làm mới dữ liệu!');
    return;
  }
  try {
    const [board, info, leases, wusers] = await Promise.all([
      ubus('system', 'board'),
      ubus('system', 'info'),
      ubus('luci-rpc', 'getDHCPLeases').catch(() => ({})),
      ubus('be7000.wifiuser', 'list').catch(() => ({}))
    ]);
    document.getElementById('mModel').textContent = board.model || 'Xiaomi BE7000';
    document.getElementById('mFw').textContent = (board.release && board.release.description) || 'OpenWrt';
    const up = info.uptime || 0;
    document.getElementById('mUptime').textContent = Math.floor(up / 86400) + 'd ' + Math.floor((up % 86400) / 3600) + 'h';
    document.getElementById('mCpu').textContent = ((info.load ? info.load[0] : 0) / 65535).toFixed(2);
    const m = info.memory || {};
    const used = Math.max(0, (m.total || 0) - ((m.free || 0) + (m.buffered || 0) + (m.cached || 0)));
    const pct = m.total ? Math.round((used / m.total) * 100) : 0;
    document.getElementById('mRam').textContent = pct + '%';
    document.getElementById('mRamBar').style.width = pct + '%';

    if (leases.dhcp_leases) {
      state.devices = leases.dhcp_leases.map(d => ({
        name: d.hostname || 'Device',
        ip: d.ipaddr || '-',
        mac: (d.macaddr || '').toUpperCase()
      }));
    }
    if (wusers && Array.isArray(wusers.users)) {
      state.wifiUsers = wusers.users;
    }
    renderWifi();
    renderWifiUsers();
    renderDevices();
  } catch (err) {
    toast('Lỗi tải dữ liệu: ' + err.message);
  }
}

function renderWifi() {
  const anyOn = state.wifi.some(w => w.enabled);
  const badge = document.getElementById('masterWifiBadge');
  badge.textContent = anyOn ? 'ONLINE' : 'OFFLINE';
  badge.className = 'badge ' + (anyOn ? 'badge-on' : 'badge-off');

  document.getElementById('wifiList').innerHTML = state.wifi.map((w, idx) => `
    <div class="list-item">
      <div>
        <strong>${w.ssid}</strong>
        <span class="badge ${w.enabled ? 'badge-on' : 'badge-off'}" style="margin-left:6px;">${w.enabled ? 'ONLINE' : 'OFFLINE'}</span>
        <div style="font-size:0.8rem;color:var(--muted);margin-top:3px;">${w.band}</div>
      </div>
      <button class="btn ${w.enabled ? 'btn-outline' : ''}" onclick="toggleSingleWifi(${idx})">${w.enabled ? 'Tắt Offline' : 'Bật Online'}</button>
    </div>
  `).join('');
}

async function toggleSingleWifi(idx) {
  state.wifi[idx].enabled = !state.wifi[idx].enabled;
  renderWifi();
  if (!state.demo) {
    await callAction('uci', 'set', { config: 'wireless', section: state.wifi[idx].id, values: { disabled: state.wifi[idx].enabled ? '0' : '1' } });
    await callAction('uci', 'commit', { config: 'wireless' });
    await callAction('rc', 'init', { name: 'network', action: 'reload' });
  }
  toast(`${state.wifi[idx].ssid} -> ${state.wifi[idx].enabled ? 'ONLINE' : 'OFFLINE'}`);
}

async function setAllWifi(enable) {
  state.wifi.forEach(w => { w.enabled = enable; });
  renderWifi();
  if (!state.demo) {
    for (const w of state.wifi) {
      await ubus('uci', 'set', { config: 'wireless', section: w.id, values: { disabled: enable ? '0' : '1' } });
    }
    await ubus('uci', 'commit', { config: 'wireless' });
    await ubus('rc', 'init', { name: 'network', action: 'reload' });
  }
  toast(enable ? 'Toàn bộ Wi-Fi đã ONLINE!' : 'Toàn bộ Wi-Fi đã OFFLINE!');
}

async function setBandMode(mode) {
  await callAction('be7000.bandmode', 'apply', {
    mode, ssid_2g: 'BE7000_Cafe', ssid_5g: 'BE7000_Cafe_5G', password: '', en_2g: 1, en_5g: 1
  }, mode === 'merged' ? 'Đã bật Gộp sóng 2.4G+5G (tự tương thích 2.4G đời cũ)' : 'Đã tách độc lập 2.4G & 5G');
}

function applyWuPreset(down, up, maxDev) {
  document.getElementById('wuDown').value = down;
  document.getElementById('wuUp').value = up;
  document.getElementById('wuMaxDev').value = maxDev;
  toast(down === 0 && up === 0 ? 'Đã chọn gói Không giới hạn (Max 2.5G)' : `Đã chọn gói ↓${down}M / ↑${up}M (Max ${maxDev} máy)`);
}

function renderWifiUsers() {
  const el = document.getElementById('wifiUserList');
  if (!el) return;
  el.innerHTML = state.wifiUsers.map((u, idx) => {
    const speed = (!u.down_mbps && !u.up_mbps) ? 'Không giới hạn' : `↓${u.down_mbps || 'Max'}M / ↑${u.up_mbps || 'Max'}M`;
    const active = u.enabled !== 0;
    return `
      <div class="list-item">
        <div>
          <strong>${u.username}</strong>
          <span class="badge ${active ? 'badge-on' : 'badge-off'}" style="margin-left:6px;">${speed}</span>
          <div style="font-size:0.8rem;color:var(--muted);margin-top:3px;">${u.note || 'Smart 802.1X'} • Max ${u.max_devices || 3} thiết bị • ${active ? 'Đang bật' : 'Tạm khóa'}</div>
        </div>
        <div class="row">
          <button class="btn btn-outline" onclick="editWifiUser(${idx})">Sửa</button>
          <button class="btn btn-outline" onclick="toggleWifiUser(${idx})">${active ? 'Khóa' : 'Mở'}</button>
          <button class="btn btn-danger" onclick="deleteWifiUser('${u.username}')">Xóa</button>
        </div>
      </div>
    `;
  }).join('');
}

function editWifiUser(idx) {
  const u = state.wifiUsers[idx];
  if (!u) return;
  document.getElementById('wuName').value = u.username;
  document.getElementById('wuPass').value = '';
  document.getElementById('wuDown').value = u.down_mbps || 0;
  document.getElementById('wuUp').value = u.up_mbps || 0;
  document.getElementById('wuMaxDev').value = u.max_devices || 3;
  toast('Đang chỉnh sửa băng thông cho ' + u.username);
}

async function saveWifiUser() {
  const username = document.getElementById('wuName').value.trim();
  const password = document.getElementById('wuPass').value;
  const down_mbps = parseInt(document.getElementById('wuDown').value || '0', 10) || 0;
  const up_mbps = parseInt(document.getElementById('wuUp').value || '0', 10) || 0;
  const max_devices = parseInt(document.getElementById('wuMaxDev').value || '3', 10) || 3;
  if (!username) { toast('Vui lòng nhập tên User Wi-Fi!'); return; }

  const note = (!down_mbps && !up_mbps) ? 'Không giới hạn • Max 2.5G' : `Smart QoS ↓${down_mbps}M/↑${up_mbps}M`;
  await callAction('be7000.wifiuser', 'add', { username, password, down_mbps, up_mbps, max_devices, enabled: 1, note },
    `Đã lưu User ${username} (${(!down_mbps && !up_mbps) ? 'Max' : `↓${down_mbps}M/↑${up_mbps}M`})`);

  state.wifiUsers = state.wifiUsers.filter(x => x.username !== username);
  state.wifiUsers.unshift({ username, down_mbps, up_mbps, max_devices, enabled: 1, note });
  document.getElementById('wuName').value = '';
  document.getElementById('wuPass').value = '';
  renderWifiUsers();
}

async function toggleWifiUser(idx) {
  const u = state.wifiUsers[idx];
  if (!u) return;
  u.enabled = u.enabled === 0 ? 1 : 0;
  await callAction('be7000.wifiuser', 'update', {
    username: u.username, password: '', down_mbps: u.down_mbps, up_mbps: u.up_mbps,
    max_devices: u.max_devices, enabled: u.enabled, note: u.note || 'Smart 802.1X'
  }, u.enabled ? `Đã mở khóa User ${u.username}` : `Đã tạm khóa User ${u.username}`);
  renderWifiUsers();
}

async function deleteWifiUser(username) {
  state.wifiUsers = state.wifiUsers.filter(x => x.username !== username);
  await callAction('be7000.wifiuser', 'delete', { username }, `Đã xóa User Wi-Fi ${username}`);
  renderWifiUsers();
}

async function applyCafePortal(enabled) {
  const shop_name = document.getElementById('cpShop')?.value.trim() || 'BE7000 Cafe & Tea';
  const banner_title = document.getElementById('cpTitle')?.value.trim() || 'Chào mừng đến với BE7000 Cafe';
  const video_url = document.getElementById('cpVideo')?.value.trim() || '';
  const banner_image_url = document.getElementById('cpBanner')?.value.trim() || '';
  const countdown_sec = parseInt(document.getElementById('cpSec')?.value || '5', 10) || 5;
  await callAction('be7000.portal', 'apply', {
    enabled, shop_name, banner_title,
    banner_subtitle: 'Wi-Fi 7 Tốc độ cao miễn phí • Chúc Quý khách ngon miệng!',
    video_url, banner_image_url, countdown_sec, require_login: 0,
    free_down_mbps: 20, free_up_mbps: 10, redirect_url: 'https://be7000-cafe-web.vercel.app'
  }, enabled ? `Đã bật Trang Chào Wi-Fi Quán Cafe (${shop_name})` : 'Đã tắt Trang Chào Wi-Fi');
}

function previewCafePortal() {
  const shop = encodeURIComponent(document.getElementById('cpShop')?.value.trim() || 'BE7000 Cafe & Tea');
  const title = encodeURIComponent(document.getElementById('cpTitle')?.value.trim() || 'Chào mừng đến với BE7000 Cafe');
  const video = encodeURIComponent(document.getElementById('cpVideo')?.value.trim() || '');
  const banner = encodeURIComponent(document.getElementById('cpBanner')?.value.trim() || '');
  const sec = encodeURIComponent(document.getElementById('cpSec')?.value || '5');
  window.open(`/portal?shop=${shop}&title=${title}&video=${video}&banner=${banner}&sec=${sec}`, '_blank');
}

function renderDevices() {
  const q = (document.getElementById('devSearch').value || '').toLowerCase();
  const filtered = state.devices.filter(d =>
    d.name.toLowerCase().includes(q) || d.ip.includes(q) || d.mac.toLowerCase().includes(q)
  );
  document.getElementById('deviceList').innerHTML = filtered.map(d => `
    <div class="list-item">
      <div>
        <strong>${d.name}</strong>
        <div style="font-size:0.8rem;color:var(--muted);font-family:monospace;">${d.ip} • ${d.mac}</div>
      </div>
      <span class="badge badge-on">Active</span>
    </div>
  `).join('');
}

async function applyIptv(en) {
  const isp = document.getElementById('iptvIsp').value;
  const vlan = isp === 'vnpt' ? '12' : (isp === 'fpt' ? '0' : '2501');
  await callAction('be7000.iptv', 'apply', { enabled: en, isp, vlan_id: vlan, udpxy_port: '4022', igmp_snooping: 1 },
    en ? `Đã bật IPTV (${isp.toUpperCase()}) + UDPXY :4022` : 'Đã tắt IPTV');
}

async function applyWebAdBlock(profile) {
  const tiktok_ads = document.getElementById('abTikTok')?.checked ? 1 : 0;
  const facebook_ads = document.getElementById('abFacebook')?.checked ? 1 : 0;
  const block_quic = document.getElementById('abQuic')?.checked ? 1 : 0;
  const isOff = profile === 'off';
  const tags = [tiktok_ads ? 'TikTok' : '', facebook_ads ? 'Facebook' : '', block_quic ? 'QUIC' : ''].filter(Boolean).join('+');
  await callAction('be7000.adblock', 'apply', {
    profile,
    force_dns: isOff ? 0 : 1,
    block_dot: (profile === 'ultimate' || profile === 'family') ? 1 : 0,
    tiktok_ads: isOff ? 0 : tiktok_ads,
    facebook_ads: isOff ? 0 : facebook_ads,
    block_quic: isOff ? 0 : block_quic
  }, isOff ? 'Đã tạm tắt Chặn quảng cáo' : `Đã bật Chặn quảng cáo ${profile.toUpperCase()} (${tags})`);
}

async function addAdBlockRule(action) {
  const inp = document.getElementById('abCustomDomain');
  const domain = (inp?.value || '').trim().toLowerCase();
  if (!domain) { toast('Vui lòng nhập tên miền!'); return; }
  await callAction('be7000.adblock', 'add_rule', { domain, action },
    action === 'block' ? `Đã chặn tên miền ${domain}` : `Đã thêm ngoại lệ (Whitelist) ${domain}`);
  inp.value = '';
}

async function runBenchmark() {
  const out = document.getElementById('benchOut');
  out.classList.remove('hidden');
  if (state.demo) {
    out.innerHTML = '<div class="lbl">Ping & DNS Benchmark</div><div class="val">1.1.1.1 (8.4 ms)</div><div class="hint">Cloudflare: 8.4 ms • Google: 14.2 ms • Quad9: 21.6 ms</div>';
    return;
  }
  try {
    const r = await ubus('be7000.turbo', 'benchmark');
    out.innerHTML = `<div class="lbl">Best DNS</div><div class="val">${r.best_dns} (${r.best_ms} ms)</div><div class="hint">CF: ${r.cloudflare_ms} ms • Google: ${r.google_ms} ms • Quad9: ${r.quad9_ms} ms</div>`;
  } catch (e) { toast(e.message); }
}

async function checkOta() {
  const el = document.getElementById('otaStatus');
  if (state.demo) {
    el.textContent = 'Demo: Có bản Firmware mới be7000-20261228 (đã xác thực SHA-256).';
    toast('Phát hiện bản cập nhật OTA mới!');
    return;
  }
  try {
    const r = await ubus('be7000.ota', 'check');
    el.textContent = r.update_available
      ? `Có bản mới ${r.latest_version} (hiện tại: ${r.current_version})`
      : `Firmware đang ở bản mới nhất (${r.current_version}).`;
  } catch (e) { toast(e.message); }
}

async function upgradeOta() {
  if (!confirm('Tải bản Firmware mới, xác thực SHA-256 và nâng cấp OTA (giữ cấu hình)?')) return;
  await callAction('be7000.ota', 'upgrade', { keep_settings: 1 }, 'Router đang tự nâng cấp OTA và khởi động lại...');
}

async function rebootRouter() {
  if (!confirm('Khởi động lại Xiaomi BE7000 ngay bây giờ?')) return;
  await callAction('system', 'reboot', {}, 'Router đang khởi động lại...');
}

async function callAction(obj, method, params, okMsg) {
  if (state.demo) { if (okMsg) toast('Demo: ' + okMsg); return; }
  try {
    await ubus(obj, method, params);
    if (okMsg) toast(okMsg);
  } catch (e) { toast('Lỗi: ' + e.message); }
}

// --- BE7000 AI Agent Chat ---
function addBotMessage(text) {
  const box = document.getElementById('chatBox');
  const div = document.createElement('div');
  div.className = 'bubble bot';
  div.textContent = text;
  box.appendChild(div);
  box.scrollTop = box.scrollHeight;
}

function addUserMessage(text) {
  const box = document.getElementById('chatBox');
  const div = document.createElement('div');
  div.className = 'bubble user';
  div.textContent = text;
  box.appendChild(div);
  box.scrollTop = box.scrollHeight;
}

async function sendChat() {
  const inp = document.getElementById('chatInput');
  const text = inp.value.trim();
  if (!text) return;
  inp.value = '';
  await agentCommand(text);
}

async function agentCommand(text) {
  addUserMessage(text);
  const lower = text.toLowerCase();
  if (lower.includes('chẩn đoán') || lower.includes('diagnose')) {
    if (state.demo) {
      addBotMessage('Chẩn đoán BE7000:\n• Điểm sức khỏe: 96/100\n• Ping 1.1.1.1: 8.4 ms\n• RAM: 28% • CPU: 0.24\n• Watchdog 24/7: Đang bật');
    } else {
      const r = await ubus('be7000.agent', 'diagnose');
      addBotMessage(`Chẩn đoán BE7000:\n• Điểm sức khỏe: ${r.health_score}/100\n• Ping: ${r.ping_ms} ms\n• RAM: ${r.ram_pct}% • CPU: ${r.cpu_load}`);
    }
  } else if (lower.includes('tự sửa') || lower.includes('heal')) {
    await callAction('be7000.agent', 'heal', {}, null);
    addBotMessage('BE7000 Agent đã dọn bộ đệm RAM và làm mới kết nối WAN/DNS thành công!');
  } else if (lower.includes('game') || lower.includes('lag')) {
    await callAction('be7000.turbo', 'apply', { mode: 'gaming' }, null);
    addBotMessage('Đã kích hoạt Gaming Low-Ping (SQM CAKE + TCP BBR + 4×4 MU-MIMO).');
  } else if (lower.includes('tăng tốc') || lower.includes('tối đa') || lower.includes('turbo')) {
    await callAction('be7000.turbo', 'apply', { mode: 'ultramax' }, null);
    addBotMessage('Đã bật TurboNet v2.0 UltraMax 2.5G + 4×4 MU-MIMO!');
  } else if (lower.includes('gộp sóng')) {
    await setBandMode('merged');
    addBotMessage('Đã bật Gộp sóng 2.4G + 5G với tương thích tự động cho thiết bị 2.4G đời cũ.');
  } else if (lower.includes('iptv')) {
    await applyIptv(1);
    addBotMessage('Đã kích hoạt IPTV + UDPXY :4022 + IGMP Snooping.');
  } else {
    addBotMessage('Bạn có thể yêu cầu: "Chẩn đoán mạng", "Tự sửa lỗi mạng", "Tăng tốc tối đa", "Chống lag game", "Gộp sóng", hoặc "Bật IPTV".');
  }
}

function openQuickSetupModal(reasonText) {
  const modal = document.getElementById('quickSetupModal');
  if (!modal) return;
  const badge = document.getElementById('qsDetectedBadge');
  if (badge && reasonText) badge.textContent = reasonText;
  modal.classList.remove('hidden');
  modal.style.display = 'flex';
}

function closeQuickSetupModal() {
  const modal = document.getElementById('quickSetupModal');
  if (!modal) return;
  modal.classList.add('hidden');
  modal.style.display = 'none';
}

function toggleAutoQuickSetupPref(checked) {
  localStorage.setItem('be7000_auto_qs_wifi', checked ? '1' : '0');
  toast(checked ? 'Đã bật tự mở Setup Nhanh khi vào Wi-Fi!' : 'Đã tắt tự mở Setup Nhanh khi vào Wi-Fi');
}

async function applyWebQuickSetup() {
  const ssid = (document.getElementById('qsSsid')?.value || 'BE7000_Cafe').trim();
  const key = (document.getElementById('qsPass')?.value || '').trim();
  const mode = document.getElementById('qsBand')?.value || 'merged';
  await callAction('be7000.bandmode', 'apply', {
    mode, en_2g: 1, en_5g: 1,
    ssid_2g: ssid, ssid_5g: mode === 'merged' ? ssid : (ssid + '_5G'),
    key
  }, null);
  await callAction('be7000.hwmax', 'boost_all', {}, `Hoàn tất Setup Nhanh Wi-Fi "${ssid}" + v3.0 Max Silicon!`);
  closeQuickSetupModal();
}

function detectWifiAndAutoOpenQuickSetup(triggerSource) {
  const enabled = localStorage.getItem('be7000_auto_qs_wifi') !== '0';
  const cb = document.getElementById('qsAutoToggle');
  if (cb) cb.checked = enabled;
  if (!enabled) return;

  const conn = navigator.connection || navigator.mozConnection || navigator.webkitConnection;
  const isWifi = conn && (conn.type === 'wifi' || conn.effectiveType === '4g');
  const isLocalRouter = /^192\.168\.|^10\.|^172\.(1[6-9]|2\d|3[01])\.|openwrt\.lan/i.test(location.hostname);
  const forceParam = new URLSearchParams(location.search).get('quicksetup') === '1';

  if (forceParam || isLocalRouter || triggerSource === 'online' || isWifi) {
    const label = isLocalRouter
      ? `Đã nhận diện Wi-Fi Router (${location.hostname}) — Tự động mở Setup Nhanh!`
      : `Đã nhận diện kết nối Wi-Fi — Tự động chuyển ngay đến Setup Nhanh!`;
    openQuickSetupModal(label);
  }
}

window.addEventListener('online', () => {
  detectWifiAndAutoOpenQuickSetup('online');
});

window.addEventListener('DOMContentLoaded', () => {
  initTetPetals();
  const saved = localStorage.getItem('be7000_remote_url');
  if (saved) document.getElementById('routerUrl').value = saved;
  detectWifiAndAutoOpenQuickSetup('load');
  // Auto-check Web Platform OTA version in background
  fetch('/ota-config.json?t=' + Date.now()).then(r => r.json()).then(cfg => {
    const prev = localStorage.getItem('be7000_web_ver');
    if (prev && prev !== cfg.web_version) {
      toast('Web đã tự cập nhật OTA lên v' + cfg.web_version + '!');
    }
    localStorage.setItem('be7000_web_ver', cfg.web_version);
  }).catch(() => {});
});
