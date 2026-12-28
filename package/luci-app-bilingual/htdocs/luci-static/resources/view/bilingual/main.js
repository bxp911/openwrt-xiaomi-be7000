'use strict';
'require view';
'require uci';
'require rpc';
'require ui';

var callSystemBoard = rpc.declare({
	object: 'system',
	method: 'board'
});

var callSystemInfo = rpc.declare({
	object: 'system',
	method: 'info'
});

var callSystemReboot = rpc.declare({
	object: 'system',
	method: 'reboot'
});

var callRcInit = rpc.declare({
	object: 'rc',
	method: 'init',
	params: [ 'name', 'action' ]
});

var callOtaCheck = rpc.declare({
	object: 'be7000.ota',
	method: 'check'
});

var callOtaUpgrade = rpc.declare({
	object: 'be7000.ota',
	method: 'upgrade',
	params: [ 'keep_settings' ]
});

var callWirelessStatus = rpc.declare({
	object: 'network.wireless',
	method: 'status'
});

var callTurboApply = rpc.declare({
	object: 'be7000.turbo',
	method: 'apply',
	params: [ 'mode' ]
});

var callTurboBenchmark = rpc.declare({
	object: 'be7000.turbo',
	method: 'benchmark'
});

var callBandModeApply = rpc.declare({
	object: 'be7000.bandmode',
	method: 'apply',
	params: [ 'mode', 'ssid_2g', 'ssid_5g', 'password', 'en_2g', 'en_5g' ]
});

function injectCafeCss() {
	if (document.getElementById('cafe-sua-theme-css')) return;
	var link = document.createElement('link');
	link.id = 'cafe-sua-theme-css';
	link.rel = 'stylesheet';
	link.href = L.resource('cafe-sua.css');
	document.head.appendChild(link);
}

function formatBytes(bytes) {
	if (!bytes || bytes <= 0) return '0 B';
	var units = ['B', 'KiB', 'MiB', 'GiB'];
	var i = 0;
	while (bytes >= 1024 && i < units.length - 1) {
		bytes /= 1024;
		i++;
	}
	return bytes.toFixed(1) + ' ' + units[i];
}

function formatUptime(sec) {
	var d = Math.floor(sec / 86400);
	var h = Math.floor((sec % 86400) / 3600);
	var m = Math.floor((sec % 3600) / 60);
	return (d > 0 ? d + 'd ' : '') + h + 'h ' + m + 'm';
}

return view.extend({
	load: function() {
		injectCafeCss();
		return Promise.all([
			uci.load('luci'),
			uci.load('argon').catch(function() { return null; }),
			callSystemBoard(),
			callSystemInfo(),
			uci.load('wireless').catch(function() { return null; }),
			callWirelessStatus().catch(function() { return {}; })
		]);
	},

	switchLanguage: function(langCode) {
		uci.set('luci', 'main', 'lang', langCode);
		return uci.save()
			.then(function() { return uci.apply(); })
			.then(function() {
				ui.addNotification(null, E('p', _('Language updated. Reloading interface...')), 'info');
				window.setTimeout(function() {
					window.location.reload();
				}, 600);
			})
			.catch(function(err) {
				ui.addNotification(null, E('p', _('Failed to change language: %s').format(err.message)), 'error');
			});
	},

	applyThemePreset: function(mode) {
		var isDark = (mode === 'dark');
		uci.set('argon', '@global[0]', 'mode', isDark ? 'dark' : 'light');
		uci.set('argon', '@global[0]', 'primary', '#8D6E63');
		uci.set('argon', '@global[0]', 'dark_primary', '#C89B6E');
		return uci.save()
			.then(function() { return uci.apply(); })
			.then(function() {
				ui.addNotification(null, E('p', _('Cafe Sữa theme updated. Reloading...')), 'info');
				window.setTimeout(function() { window.location.reload(); }, 600);
			})
			.catch(function(err) {
				ui.addNotification(null, E('p', _('Theme update failed: %s').format(err.message)), 'error');
			});
	},

	runQuickAction: function(serviceName, label) {
		ui.addNotification(null, E('p', _('Running: %s...').format(label)), 'info');
		return callRcInit(serviceName, 'restart')
			.then(function() {
				ui.addNotification(null, E('p', _('Completed: %s').format(label)), 'info');
			})
			.catch(function(err) {
				ui.addNotification(null, E('p', _('Action failed: %s').format(err.message)), 'error');
			});
	},

	confirmReboot: function() {
		if (!window.confirm(_('Reboot Xiaomi BE7000 now?'))) return;
		callSystemReboot().then(function() {
			ui.addNotification(null, E('p', _('Router is rebooting...')), 'info');
		});
	},

	setWifiSectionState: function(sectionId, enable) {
		uci.set('wireless', sectionId, 'disabled', enable ? '0' : '1');
		return uci.save()
			.then(function() { return uci.apply(); })
			.then(function() { return callRcInit('network', 'reload'); })
			.then(function() {
				ui.addNotification(null, E('p', enable ? _('Wi-Fi turned ONLINE.') : _('Wi-Fi turned OFFLINE.')), 'info');
				window.setTimeout(function() { window.location.reload(); }, 800);
			})
			.catch(function(err) {
				ui.addNotification(null, E('p', _('Failed to update Wi-Fi: %s').format(err.message)), 'error');
			});
	},

	setAllWifiState: function(enable) {
		var ifaces = uci.sections('wireless', 'wifi-iface') || [];
		ifaces.forEach(function(sec) {
			uci.set('wireless', sec['.name'], 'disabled', enable ? '0' : '1');
		});
		return uci.save()
			.then(function() { return uci.apply(); })
			.then(function() { return callRcInit('network', 'reload'); })
			.then(function() {
				ui.addNotification(null, E('p', enable ? _('All Wi-Fi networks are now ONLINE.') : _('All Wi-Fi networks are now OFFLINE.')), 'info');
				window.setTimeout(function() { window.location.reload(); }, 800);
			})
			.catch(function(err) {
				ui.addNotification(null, E('p', _('Failed to toggle all Wi-Fi: %s').format(err.message)), 'error');
			});
	},

	applyTurboProfile: function(mode, label) {
		ui.addNotification(null, E('p', _('Applying TurboNet profile: %s...').format(label)), 'info');
		return callTurboApply(mode).then(function(res) {
			if (res && res.ok) {
				ui.addNotification(null, E('p', _('TurboNet active: %s').format(label)), 'info');
			} else {
				ui.addNotification(null, E('p', _('TurboNet failed.')), 'error');
			}
		}).catch(function(err) {
			ui.addNotification(null, E('p', _('TurboNet error: %s').format(err.message)), 'error');
		});
	},

	runTurboBenchmark: function() {
		ui.addNotification(null, E('p', _('Benchmarking DNS latency (1.1.1.1 / 8.8.8.8 / 9.9.9.9)...')), 'info');
		return callTurboBenchmark().then(function(res) {
			if (res && res.ok) {
				ui.addNotification(null, E('p', _('Best DNS: %s (%s ms) • CF: %s ms • Google: %s ms').format(
					res.best_dns, res.best_ms, res.cloudflare_ms, res.google_ms
				)), 'info');
			}
		}).catch(function(err) {
			ui.addNotification(null, E('p', _('Benchmark error: %s').format(err.message)), 'error');
		});
	},

	switchBandMode: function(mode) {
		var label = (mode === 'merged') ? _('Merged Smart Connect (2.4G + 5G)') : _('Split Independent (2.4G & 5G)');
		ui.addNotification(null, E('p', _('Applying band mode: %s...').format(label)), 'info');
		return callBandModeApply(mode, 'BE7000_Cafe_2.4G', 'BE7000_Cafe_5G', '', 1, 1).then(function(res) {
			if (res && res.ok) {
				ui.addNotification(null, E('p', _('Band mode active: %s').format(label)), 'info');
				window.setTimeout(function() { window.location.reload(); }, 900);
			}
		}).catch(function(err) {
			ui.addNotification(null, E('p', _('Band mode error: %s').format(err.message)), 'error');
		});
	},

	checkFirmwareOta: function() {
		ui.addNotification(null, E('p', _('Checking OTA firmware server...')), 'info');
		return callOtaCheck().then(L.bind(function(res) {
			if (!res || !res.ok) {
				ui.addNotification(null, E('p', _('OTA check failed: %s').format((res && res.error) || 'unknown')), 'error');
				return;
			}
			if (res.update_available) {
				if (window.confirm(_('New firmware %s available (current: %s). Download, verify SHA-256, and install OTA now?').format(res.latest_version, res.current_version))) {
					this.startFirmwareOta();
				}
			} else {
				ui.addNotification(null, E('p', _('Firmware is up to date (%s).').format(res.current_version)), 'info');
			}
		}, this)).catch(function(err) {
			ui.addNotification(null, E('p', _('OTA check error: %s').format(err.message)), 'error');
		});
	},

	startFirmwareOta: function() {
		ui.addNotification(null, E('p', _('Downloading and verifying OTA firmware. Do not power off router...')), 'info');
		return callOtaUpgrade(1).then(function(res) {
			if (res && res.ok) {
				ui.addNotification(null, E('p', _('OTA upgrade started! Router will reboot automatically.')), 'info');
			} else {
				ui.addNotification(null, E('p', _('OTA upgrade failed: %s').format((res && res.error) || 'unknown')), 'error');
			}
		}).catch(function(err) {
			ui.addNotification(null, E('p', _('OTA upgrade error: %s').format(err.message)), 'error');
		});
	},

	render: function(data) {
		var board = data[2] || {};
		var info = data[3] || {};
		var currentLang = uci.get('luci', 'main', 'lang') || 'auto';
		var argonMode = uci.get('argon', '@global[0]', 'mode') || 'light';

		var mem = info.memory || {};
		var memTotal = mem.total || 0;
		var memFree = (mem.free || 0) + (mem.buffered || 0) + (mem.cached || 0);
		var memUsed = Math.max(0, memTotal - memFree);
		var memPct = memTotal > 0 ? Math.round((memUsed / memTotal) * 100) : 0;
		var loadArr = info.load || [0, 0, 0];
		var load1 = (loadArr[0] / 65535).toFixed(2);

		var langOptions = [
			{
				code: 'vi',
				label: 'Tiếng Việt (Vietnamese)',
				desc: _('Switch LuCI web interface to Vietnamese.')
			},
			{
				code: 'en',
				label: 'English (Tiếng Anh)',
				desc: _('Switch LuCI web interface to English.')
			},
			{
				code: 'auto',
				label: _('Auto (Browser Default / Tự động)'),
				desc: _('Automatically match your web browser language.')
			}
		];

		var langRows = langOptions.map(L.bind(function(opt) {
			var isActive = (currentLang === opt.code);
			return E('div', { 'class': 'cafe-lang-row' + (isActive ? ' active' : '') }, [
				E('div', {}, [
					E('strong', { 'style': 'color:#3E2723; font-size:1.02em;' }, opt.label),
					E('div', { 'style': 'color:#795548; font-size:0.88em; margin-top:2px;' }, opt.desc)
				]),
				E('button', {
					'class': 'cafe-btn',
					'disabled': isActive ? 'disabled' : null,
					'click': L.bind(this.switchLanguage, this, opt.code)
				}, isActive ? _('Active') : _('Switch'))
			]);
		}, this));

		var wifiIfaces = uci.sections('wireless', 'wifi-iface') || [];
		var anyWifiOnline = wifiIfaces.some(function(s) { return s.disabled !== '1'; });
		var wifiRows = wifiIfaces.map(L.bind(function(sec) {
			var isOnline = (sec.disabled !== '1');
			var ssidName = sec.ssid || sec['.name'];
			var devName = sec.device || 'radio';
			return E('div', { 'class': 'cafe-wifi-row' }, [
				E('div', {}, [
					E('div', { 'style': 'display:flex; align-items:center; gap:8px;' }, [
						E('strong', { 'style': 'color:#3E2723;' }, ssidName),
						E('span', { 'class': 'cafe-pill ' + (isOnline ? 'cafe-pill-online' : 'cafe-pill-offline') },
							isOnline ? 'ONLINE' : 'OFFLINE')
					]),
					E('div', { 'style': 'color:#795548; font-size:0.85em; margin-top:3px;' },
						devName + ' • ' + (sec.encryption || 'open'))
				]),
				E('button', {
					'class': isOnline ? 'cafe-btn cafe-btn-outline' : 'cafe-btn',
					'click': L.bind(this.setWifiSectionState, this, sec['.name'], !isOnline)
				}, isOnline ? _('Turn Offline') : _('Turn Online'))
			]);
		}, this));

		return E('div', { 'class': 'cbi-map' }, [
			E('div', { 'class': 'cafe-hero' }, [
				E('h2', {}, 'Xiaomi BE7000 — ' + _('Cafe Sữa Edition')),
				E('p', {}, _('Bilingual English / Vietnamese OpenWrt Dashboard with warm milk-coffee styling.')),
				E('span', { 'class': 'cafe-badge' }, (board.release && board.release.description) || 'OpenWrt Qualcomm IPQ9554')
			]),

			E('div', { 'class': 'cafe-section' }, [
				E('h3', {}, _('Wi-Fi Online / Offline Control')),
				E('div', { 'class': 'cafe-actions', 'style': 'margin-bottom:14px;' }, [
					E('span', { 'class': 'cafe-pill ' + (anyWifiOnline ? 'cafe-pill-online' : 'cafe-pill-offline') },
						anyWifiOnline ? _('Master Wi-Fi: ONLINE') : _('Master Wi-Fi: OFFLINE')),
					E('button', {
						'class': 'cafe-btn',
						'click': L.bind(this.setAllWifiState, this, true)
					}, _('All Wi-Fi Online')),
					E('button', {
						'class': 'cafe-btn cafe-btn-outline',
						'click': L.bind(this.setAllWifiState, this, false)
					}, _('All Wi-Fi Offline')),
					E('button', {
						'class': 'cafe-btn cafe-btn-outline',
						'click': L.bind(this.switchBandMode, this, 'merged')
					}, _('Merge 2.4G + 5G')),
					E('button', {
						'class': 'cafe-btn cafe-btn-outline',
						'click': L.bind(this.switchBandMode, this, 'split')
					}, _('Split 2.4G / 5G'))
				]),
				E('div', {}, wifiRows.length ? wifiRows : [
					E('p', { 'style': 'color:#795548;' }, _('No wireless interfaces detected yet.'))
				])
			]),

			E('div', { 'class': 'cafe-grid' }, [
				E('div', { 'class': 'cafe-card' }, [
					E('div', { 'class': 'cafe-card-label' }, _('Memory Usage')),
					E('div', { 'class': 'cafe-card-value' }, memPct + '%'),
					E('div', { 'class': 'cafe-card-sub' }, formatBytes(memUsed) + ' / ' + formatBytes(memTotal)),
					E('div', { 'class': 'cafe-progress-track' }, [
						E('div', { 'class': 'cafe-progress-fill', 'style': 'width:' + memPct + '%;' })
					])
				]),
				E('div', { 'class': 'cafe-card' }, [
					E('div', { 'class': 'cafe-card-label' }, _('CPU Load (1m)')),
					E('div', { 'class': 'cafe-card-value' }, load1),
					E('div', { 'class': 'cafe-card-sub' }, board.system || 'Quad-Core Cortex-A73')
				]),
				E('div', { 'class': 'cafe-card' }, [
					E('div', { 'class': 'cafe-card-label' }, _('Uptime')),
					E('div', { 'class': 'cafe-card-value' }, formatUptime(info.uptime || 0)),
					E('div', { 'class': 'cafe-card-sub' }, _('Kernel') + ': ' + (board.kernel || '-'))
				]),
				E('div', { 'class': 'cafe-card' }, [
					E('div', { 'class': 'cafe-card-label' }, _('Device Model')),
					E('div', { 'class': 'cafe-card-value' }, 'BE7000'),
					E('div', { 'class': 'cafe-card-sub' }, (board.release && board.release.target) || 'qualcommbe/ipq95xx')
				])
			]),

			E('div', { 'class': 'cafe-section' }, [
				E('h3', {}, _('TurboNet 2.5G Acceleration (BBR + 4-Core RPS + Offload)')),
				E('div', { 'class': 'cafe-actions' }, [
					E('button', {
						'class': 'cafe-btn',
						'click': L.bind(this.applyTurboProfile, this, 'max_speed', _('Max Speed 2.5G'))
					}, _('Max Speed 2.5G')),
					E('button', {
						'class': 'cafe-btn cafe-btn-outline',
						'click': L.bind(this.applyTurboProfile, this, 'gaming', _('Gaming Low-Ping (CAKE)'))
					}, _('Gaming Low-Ping (CAKE)')),
					E('button', {
						'class': 'cafe-btn cafe-btn-outline',
						'click': L.bind(this.applyTurboProfile, this, 'balanced', _('Smart Balanced'))
					}, _('Smart Balanced')),
					E('button', {
						'class': 'cafe-btn cafe-btn-outline',
						'click': L.bind(this.runTurboBenchmark, this)
					}, _('Ping & DNS Benchmark'))
				])
			]),

			E('div', { 'class': 'cafe-section' }, [
				E('h3', {}, _('Quick Language Switcher')),
				E('div', {}, langRows)
			]),

			E('div', { 'class': 'cafe-section' }, [
				E('h3', {}, _('Cafe Sữa Appearance & Quick Controls')),
				E('div', { 'class': 'cafe-actions' }, [
					E('button', {
						'class': 'cafe-btn' + (argonMode === 'light' ? '' : ' cafe-btn-outline'),
						'click': L.bind(this.applyThemePreset, this, 'light')
					}, _('Cafe Sữa Light')),
					E('button', {
						'class': 'cafe-btn' + (argonMode === 'dark' ? '' : ' cafe-btn-outline'),
						'click': L.bind(this.applyThemePreset, this, 'dark')
					}, _('Espresso Dark')),
					E('button', {
						'class': 'cafe-btn cafe-btn-outline',
						'click': L.bind(this.runQuickAction, this, 'network', _('Restart Network'))
					}, _('Restart Network')),
					E('button', {
						'class': 'cafe-btn cafe-btn-outline',
						'click': L.bind(this.runQuickAction, this, 'dnsmasq', _('Restart DNS'))
					}, _('Restart DNS')),
					E('button', {
						'class': 'cafe-btn cafe-btn-outline',
						'click': L.bind(this.checkFirmwareOta, this)
					}, _('Check Firmware OTA')),
					E('button', {
						'class': 'cafe-btn',
						'style': 'background:#6D2E2E !important;',
						'click': L.bind(this.confirmReboot, this)
					}, _('Reboot Router'))
				])
			])
		]);
	},

	handleSaveApply: null,
	handleSave: null,
	handleReset: null
});
