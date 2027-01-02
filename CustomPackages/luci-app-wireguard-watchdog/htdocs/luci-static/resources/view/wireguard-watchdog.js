'use strict';
'require form';
'require fs';
'require uci';
'require ui';
'require view';

var STATUS_LABELS = {
	healthy: _('正常'),
	updated: _('已更新'),
	refreshed: _('已刷新'),
	unchanged: _('未变化'),
	unresolved: _('解析失败'),
	iface_down: _('接口未启动'),
	error: _('更新失败')
};

function isIpLiteral(val) {
	if (!val)
		return false;
	if (val.indexOf(':') !== -1)
		return true;
	var parts = val.split('.');
	if (parts.length !== 4)
		return false;
	return parts.every(function(p) {
		return /^\d{1,3}$/.test(p) && Number(p) >= 0 && Number(p) <= 255;
	});
}

function parseState(raw) {
	var map = {};
	if (!raw)
		return { lastSync: '-', map: map };

	var lines = raw.trim().split('\n');
	var lastSync = lines.shift() || '-';

	lines.forEach(function(line) {
		var parts = line.split('|');
		if (parts.length >= 8) {
			var key = parts[0] + '|' + parts[1];
			map[key] = {
				curEp: parts[4],
				resolvedEp: parts[5],
				method: parts[6],
				status: parts[7]
			};
		}
	});

	return { lastSync: lastSync, map: map };
}

function renderStatusBar(lastSync, cronRaw) {
	var cronActive = (cronRaw || '').indexOf('/usr/sbin/wg-watchdog') !== -1;

	return [
		E('div', {}, [
			E('strong', {}, _('Cron 巡检：')),
			cronActive
				? E('span', { 'style': 'color:#2e7d32;' }, _('已启用'))
				: E('span', { 'style': 'color:#757575;' }, _('未启用'))
		]),
		E('div', {}, [
			E('strong', {}, _('上次同步：')),
			E('span', {}, lastSync || '-')
		])
	];
}

function findPeerCfg(iface, pubkey) {
	var found = null;
	uci.sections('wg_watchdog', 'peer', function(sec) {
		if (!found && sec.iface === iface && sec.public_key === pubkey)
			found = sec['.name'];
	});
	return found;
}

function ensurePeerCfg(iface, pubkey) {
	var sid = findPeerCfg(iface, pubkey);
	if (!sid) {
		sid = uci.add('wg_watchdog', 'peer');
		uci.set('wg_watchdog', sid, 'iface', iface);
		uci.set('wg_watchdog', sid, 'public_key', pubkey);
	}
	return sid;
}

return view.extend({
	load: function() {
		return Promise.all([
			L.resolveDefault(fs.read_direct('/var/run/wg-watchdog.state'), ''),
			L.resolveDefault(fs.read_direct('/etc/crontabs/root'), ''),
			uci.load('network'),
			uci.load('wg_watchdog')
		]);
	},

	render: function(data) {
		var state = parseState(data[0] || '');
		var cronRaw = data[1] || '';

		/* Collect all WireGuard peers with hostname endpoints from /etc/config/network */
		var peerMap = {};
		var peerIds = [];

		uci.sections('network', 'interface', function(ifSec) {
			if (ifSec.proto !== 'wireguard')
				return;
			var iface = ifSec['.name'];
			uci.sections('network', 'wireguard_' + iface, function(pSec) {
				if (pSec.disabled === '1')
					return;
				var pubkey = pSec.public_key || '';
				var host = pSec.endpoint_host || '';
				if (!pubkey || !host || isIpLiteral(host))
					return;

				var id = pSec['.name'];
				peerMap[id] = {
					iface: iface,
					pubkey: pubkey,
					label: pSec.description || (pubkey.slice(0, 10) + '...'),
					host: host,
					port: pSec.endpoint_port || ''
				};
				peerIds.push(id);
			});
		});

		var statusBar = E('div', {
			'style': 'display:flex; flex-wrap:wrap; align-items:center; gap:16px;'
		}, renderStatusBar(state.lastSync, cronRaw));

		var syncBtn = E('button', {
			'class': 'btn cbi-button cbi-button-apply',
			'click': function(ev) {
				var btn = ev.currentTarget;
				btn.disabled = true;
				fs.exec('/usr/sbin/wg-watchdog', [ 'sync', '--force' ]).then(function() {
					ui.addNotification(null, E('p', _('已完成一次强制同步，正在刷新页面…')), 'info');
					window.setTimeout(function() { window.location.reload(); }, 600);
				}).catch(function(err) {
					ui.addNotification(null, E('p', _('同步失败：') + err.message), 'error');
					btn.disabled = false;
				});
			}
		}, _('立即同步'));

		var m = new form.Map('wg_watchdog', _('WireGuard Watchdog'),
			_('按对端显式勾选监控并指定 DNS 解析方式（留空即标准 DDNS 解析）。使用 cron 定时巡检与热插拔触发，零常驻进程。'));

		/* Status section */
		var st = m.section(form.NamedSection, 'config', 'wg_watchdog', _('运行状态'));
		st.addremove = false;
		st.render = function() {
			return E('div', { 'class': 'cbi-section' }, [
				E('h3', {}, _('运行状态')),
				E('div', { 'class': 'cbi-section-node', 'style': 'padding:10px 14px;' }, [
					statusBar,
					E('div', { 'style': 'margin-top:12px;' }, [ syncBtn ])
				])
			]);
		};

		/* Per-peer table section */
		if (peerIds.length > 0) {
			if (!document.getElementById('wg-watchdog-table-style')) {
				document.head.appendChild(E('style', { 'id': 'wg-watchdog-table-style' }, [
					'#cbi-wg_watchdog-peer .table { width: 100%; table-layout: fixed; }',
					'#cbi-wg_watchdog-peer .th, #cbi-wg_watchdog-peer .td { padding: 8px 10px; vertical-align: middle; }',
					'#cbi-wg_watchdog-peer .td[data-name="_iface"], #cbi-wg_watchdog-peer .th[data-name="_iface"] { width: 10%; white-space: nowrap; }',
					'#cbi-wg_watchdog-peer .td[data-name="_peer"], #cbi-wg_watchdog-peer .th[data-name="_peer"] { width: 14%; }',
					'#cbi-wg_watchdog-peer .td[data-name="_host"], #cbi-wg_watchdog-peer .th[data-name="_host"] { width: 23%; word-break: break-all; }',
					'#cbi-wg_watchdog-peer .td[data-name="_status"], #cbi-wg_watchdog-peer .th[data-name="_status"] { width: 25%; }',
					'#cbi-wg_watchdog-peer .td[data-name="_enabled"], #cbi-wg_watchdog-peer .th[data-name="_enabled"] { width: 10%; text-align: center; white-space: nowrap; }',
					'#cbi-wg_watchdog-peer .td[data-name="_method"], #cbi-wg_watchdog-peer .th[data-name="_method"] { width: 18%; white-space: nowrap; }',
					'#cbi-wg_watchdog-peer .td[data-name="_method"] select, #cbi-wg_watchdog-peer .td[data-name="_method"] .cbi-input-select { width: 100%; min-width: 145px; max-width: 220px; box-sizing: border-box; }',
					'#cbi-wg_watchdog-peer .td[data-name="_enabled"] .cbi-checkbox { justify-content: center; }'
				].join('\n')));
			}

			var ps = m.section(form.TableSection, 'peer', _('WireGuard 对端列表'),
				_('自动列举「网络 → 接口」中 Endpoint Host 为域名的 WireGuard 对端。勾选「启用监控」后，握手超时会自动按所选方式重解析并更新 Endpoint；标准 DDNS 域名也需勾选（解析方式选「标准解析 (DDNS)」）才能在 IP 变动后自动重连。'));
			ps.addremove = false;
			ps.anonymous = true;
			ps.cfgsections = function() {
				return peerIds;
			};

			var po;

			po = ps.option(form.DummyValue, '_iface', _('接口'));
			po.width = '10%';
			po.cfgvalue = function(section_id) {
				return peerMap[section_id] ? peerMap[section_id].iface : '-';
			};

			po = ps.option(form.DummyValue, '_peer', _('对端'));
			po.width = '14%';
			po.cfgvalue = function(section_id) {
				return peerMap[section_id] ? peerMap[section_id].label : '-';
			};

			po = ps.option(form.DummyValue, '_host', _('Endpoint 域名'));
			po.width = '23%';
			po.cfgvalue = function(section_id) {
				var p = peerMap[section_id];
				if (!p)
					return '-';
				return p.port ? (p.host + ':' + p.port) : p.host;
			};

			po = ps.option(form.DummyValue, '_status', _('当前 Endpoint / 状态'));
			po.width = '25%';
			po.cfgvalue = function(section_id) {
				var p = peerMap[section_id];
				if (!p)
					return '-';
				var info = state.map[p.iface + '|' + p.pubkey];
				if (!info)
					return '-';
				var label = STATUS_LABELS[info.status] || info.status;
				return info.curEp && info.curEp !== '-' ? (info.curEp + ' (' + label + ')') : label;
			};

			po = ps.option(form.Flag, '_enabled', _('启用监控'));
			po.width = '10%';
			po.default = po.disabled;
			po.rmempty = false;
			po.cfgvalue = function(section_id) {
				var p = peerMap[section_id];
				if (!p)
					return '0';
				var sid = findPeerCfg(p.iface, p.pubkey);
				return sid ? (uci.get('wg_watchdog', sid, 'enabled') || '0') : '0';
			};
			po.write = function(section_id, value) {
				var p = peerMap[section_id];
				if (!p)
					return;
				var sid = ensurePeerCfg(p.iface, p.pubkey);
				uci.set('wg_watchdog', sid, 'enabled', value === '1' ? '1' : '0');
			};
			po.remove = function(section_id) {
				var p = peerMap[section_id];
				if (!p)
					return;
				var sid = findPeerCfg(p.iface, p.pubkey);
				if (sid)
					uci.set('wg_watchdog', sid, 'enabled', '0');
			};

			po = ps.option(form.ListValue, '_method', _('解析方式'));
			po.width = '18%';
			po.value('', _('标准解析 (DDNS)'));
			po.value('ip4p', 'IP4P (AAAA)');
			po.value('srv', 'SRV');
			po.value('txt', 'TXT');
			po.value('https', 'HTTPS (SVCB)');
			po.default = '';
			po.cfgvalue = function(section_id) {
				var p = peerMap[section_id];
				if (!p)
					return '';
				var sid = findPeerCfg(p.iface, p.pubkey);
				return sid ? (uci.get('wg_watchdog', sid, 'method') || '') : '';
			};
			po.write = function(section_id, value) {
				var p = peerMap[section_id];
				if (!p)
					return;
				var sid = findPeerCfg(p.iface, p.pubkey);
				if (!sid) {
					if (!value)
						return;
					sid = ensurePeerCfg(p.iface, p.pubkey);
				}
				if (value)
					uci.set('wg_watchdog', sid, 'method', value);
				else
					uci.unset('wg_watchdog', sid, 'method');
			};
			po.remove = function(section_id) {
				var p = peerMap[section_id];
				if (!p)
					return;
				var sid = findPeerCfg(p.iface, p.pubkey);
				if (sid)
					uci.unset('wg_watchdog', sid, 'method');
			};
		} else {
			var empty = m.section(form.NamedSection, 'config', 'wg_watchdog', _('WireGuard 对端列表'));
			empty.addremove = false;
			empty.render = function() {
				return E('div', { 'class': 'cbi-section' }, [
					E('h3', {}, _('WireGuard 对端列表')),
					E('div', { 'class': 'cbi-section-node', 'style': 'padding:10px 14px; color:#757575;' },
						_('未检测到 Endpoint Host 为域名的 WireGuard 对端。请先在「网络 → 接口」中配置 WireGuard 对端。'))
				]);
			};
		}

		/* Global settings */
		var s = m.section(form.NamedSection, 'config', 'wg_watchdog', _('基本设置'));
		s.addremove = false;

		var o;

		o = s.option(form.Flag, 'enabled', _('启用'),
			_('启用后将写入 cron 定时任务，并在 WAN / WireGuard 接口上线时自动同步。'));
		o.default = o.enabled;
		o.rmempty = false;

		o = s.option(form.Value, 'interval', _('巡检间隔（分钟）'),
			_('cron 执行间隔，范围 1–59 分钟。推荐 1 分钟。'));
		o.datatype = 'range(1,59)';
		o.default = '1';
		o.rmempty = false;

		o = s.option(form.Value, 'handshake_timeout', _('握手超时阈值（秒）'),
			_('仅当握手超过该秒数或尚未握手时才执行解析。最小 30 秒。'));
		o.datatype = 'and(uinteger,min(30))';
		o.default = '150';
		o.rmempty = false;

		o = s.option(form.Flag, 'force_query', _('每次巡检强制查询 DNS'),
			_('开启后每次 cron 巡检都会查询 DNS（无视握手是否正常），适合排查测试。'));
		o.default = o.disabled;
		o.rmempty = false;

		o = s.option(form.DynamicList, 'dns_server', _('外部 DNS 服务器'),
			_('按顺序查询 IP4P / SRV / TXT 记录，用于绕过本地或内网 DNS 的 filter_aaaa 过滤。留空使用系统默认 DNS。'));
		o.datatype = 'ipaddr';
		o.placeholder = '223.5.5.5';

		o = s.option(form.Value, 'srv_service', _('SRV 服务名'),
			_('用于拼接 _<服务名>._udp.<域名> 查询 SRV 记录（当 Peer 域名未以 _ 开头时）。'));
		o.default = 'wireguard';
		o.placeholder = 'wireguard';

		o = s.option(form.Value, 'doh_url', _('HTTPS/SVCB DoH 接口'),
			_('当系统未安装 dig 时，通过 uclient-fetch/curl 调用该 DoH JSON 接口查询 Type 65 记录。'));
		o.default = 'https://dns.alidns.com/resolve';
		o.placeholder = 'https://dns.alidns.com/resolve';

		return m.render();
	}
});
