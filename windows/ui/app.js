'use strict';

const BUILTIN_SNIS = [
  'www.balenciaga.com', 'www.beneteau.com', 'www.bottegaveneta.com', 'www.choicehotels.com',
  'www.concur.com', 'www.dell.com', 'www.etam.com', 'www.frenchbee.com',
  'www.fullertonhotels.com', 'www.hansgrohe.com', 'www.hitachi-hightech.com', 'www.intervalworld.com',
  'www.keurigdrpepper.com', 'www.lacoste.com', 'www.loewe.com', 'www.maersk.com',
  'www.maxongroup.com', 'www.moet.com', 'www.parkhotelgroup.com', 'www.repsol.com',
  'www.scalemates.com', 'www.sephora.fr', 'www.siriusxm.com', 'www.statsperform.com',
  'www.swarovski.com', 'www.trivago.com', 'www.trivago.hk', 'www.trivago.jp',
  'www.weatherford.com',
];

const GROUPS = [
  { name: '全球拦截', file: 'global-reject.txt', fixed: 'block' },
  { name: '应用净化', file: 'app-purify.txt', fixed: 'block' },
  { name: '王者荣耀国际服', file: 'honor-of-kings.txt', fixed: null },
  { name: '全球直连', file: 'global-direct.txt', fixed: 'direct' },
  { name: '微软服务', file: 'microsoft.txt', fixed: null, def: 'DIRECT' },
  { name: '苹果服务', file: 'apple.txt', fixed: null, def: 'DIRECT' },
  { name: '电报信息', file: 'telegram.txt', fixed: null },
  { name: 'OpenAI', file: 'openai.txt', fixed: null },
  { name: '油管视频', file: 'youtube.txt', fixed: null },
  { name: '奈飞视频', file: 'netflix.txt', fixed: null },
  { name: 'TikTok', file: 'tiktok.txt', fixed: null },
  { name: '国外媒体', file: 'foreign-media.txt', fixed: null },
];

const LAN_CIDRS = ['10.0.0.0/8', '100.64.0.0/10', '169.254.0.0/16', '172.16.0.0/12',
  '192.0.0.0/8'.replace('/8', '/24'), '192.168.0.0/16', '198.18.0.0/15'];

const BUILTIN_DIRECT = [
  'douyin.com', 'douyinvod.com', 'douyincdn.com', 'douyinstatic.com', 'douyinpic.com',
  'douyinliving.com', 'iesdouyin.com', 'amemv.com', 'snssdk.com', 'byteimg.com',
  'bytecdntp.com', 'bytetos.com', 'ixigua.com', 'toutiao.com', 'toutiaoimg.com',
  'kuaishou.com', 'yximgs.com', 'kwimgs.com', 'gifshow.com', 'kuaishouzt.com',
  'bilibili.com', 'hdslb.com', 'bilivideo.com', 'iqiyi.com', 'iqiyipic.com',
  'youku.com', 'ykimg.com', 'mgtv.com', 'baidu.com', 'bdstatic.com', 'bdimg.com',
  'qq.com', 'gtimg.com', 'qpic.cn', 'weixin.qq.com', 'alipay.com', 'taobao.com',
  'tmall.com', 'alicdn.com', 'jd.com', 'jdimg.com', '360buyimg.com',
  'pinduoduo.com', 'yangkeduo.com', 'pddpic.com', 'meituan.com', 'meituan.net',
  'dianping.com', 'dpfile.com', 'ele.me', '163.com', '126.com', 'netease.com',
  'sina.com.cn', 'sinaimg.cn', 'weibo.com', 'zhihu.com', 'zhimg.com',
  'xiaohongshu.com', 'xhscdn.com', 'douban.com', 'huya.com', 'douyu.com',
  'acfun.cn', 'amap.com', 'autonavi.com', '12306.cn', 'gov.cn', 'edu.cn',
  'icbc.com.cn', 'ccb.com', 'abchina.com', 'boc.cn', 'bankcomm.com', 'cmbchina.com',
  'pingan.com', 'sf-express.com', 'cainiao.com', 'sogou.com', '360.cn', 'xunlei.com',
  'feishu.cn', 'dingtalk.com',
];

const state = {
  nodes: [],
  activeId: null,
  settings: { ruleMode: 0, ipv6Mode: 'direct', paths: 4, fecTarget: '0.0005', debugLog: false, winMode: 'proxy', tunLast: 2 },
  groupSel: {},
  customRules: '',
};
let platformInfo = { platform: 'android', version: '0.4.6', configDir: '' };
let coreVersion = '';
let connected = false;
let busy = false;
let currentPage = 'home';
let lastStatus = null;
let lastBytes = null;
let speedText = '↑ 0 B/s  ↓ 0 B/s';
let editingNodeId = null;
let importMode = false;
let groupRulesCache = {};
let logTimer = null;
let statusTimer = null;
let confirmResolve = null;

const $ = (id) => document.getElementById(id);

function uid() {
  return 'n' + Math.random().toString(36).slice(2, 10) + Date.now().toString(36);
}
function esc(s) {
  return String(s == null ? '' : s).replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
}
function toast(msg, isErr) {
  const el = document.createElement('div');
  el.className = 'toast';
  if (isErr) el.style.background = 'rgba(185,28,28,.95)';
  el.textContent = msg;
  document.body.appendChild(el);
  setTimeout(() => el.remove(), 2600);
}
function loadState() {
  try {
    const raw = localStorage.getItem('tsuxray_state_v1');
    if (!raw) return;
    const s = JSON.parse(raw);
    if (Array.isArray(s.nodes)) state.nodes = s.nodes;
    if (s.settings) Object.assign(state.settings, s.settings);
    if (typeof state.settings.ipv6Mode === 'number') state.settings.ipv6Mode = ['direct', 'block', 'direct', 'tunnel'][state.settings.ipv6Mode] || 'direct';
    if (s.groupSel) state.groupSel = s.groupSel;
    if (typeof s.customRules === 'string') state.customRules = s.customRules;
    state.activeId = s.activeId || (state.nodes[0] && state.nodes[0].id) || null;
  } catch (_) {}
  if (!state.nodes.length) {
    state.nodes.push(defaultNode());
    state.activeId = state.nodes[0].id;
  }
  if (state.settings.tunLast == null) {
    state.settings.tunLast = platformInfo.platform === 'android'
      ? 64 + Math.floor(Math.random() * 187)
      : 2;
  }
  for (const g of GROUPS) {
    if (g.fixed) continue;
    if (!state.groupSel[g.name]) state.groupSel[g.name] = g.def || 'PROXY';
  }
  saveState();
}
function defaultNode() {
  return {
    id: uid(), name: '新节点', server: '', port: 15300, password: '',
    fec: true, streams: true, transport: 'faketcp-auto', look: 'quic', sni: '',
  };
}
function saveState() {
  try { localStorage.setItem('tsuxray_state_v1', JSON.stringify(state)); } catch (_) {}
}
function activeNode() {
  return state.nodes.find((n) => n.id === state.activeId) || state.nodes[0] || null;
}
function nodeName(n) {
  return (n.name || n.server || 'node').trim() || 'node';
}
function uniqueCoreNames(nodes) {
  const used = new Map();
  const out = new Map();
  for (const n of nodes) {
    let base = nodeName(n);
    let name = base, i = 2;
    while ([...used.values()].includes(name)) { name = base + ' #' + i; i++; }
    used.set(n.id, name);
    out.set(n.id, name);
  }
  return out;
}

async function bridge(method, ...args) {
  const payload = JSON.stringify(args);
  if (window.tsuxray && window.tsuxray.call) {
    return JSON.parse(await window.tsuxray.call(method, payload));
  }
  if (window.AndroidBridge && window.AndroidBridge.call) {
    return JSON.parse(window.AndroidBridge.call(method, payload));
  }
  throw new Error('未找到原生桥接');
}

function nodeURI(n) {
  const cred = encodeURIComponent(n.password || '');
  const host = (n.server || '').trim().replace(/^\[|\]$/g, '');
  const ep = host.includes(':') ? `[${host}]:${n.port}` : `${host}:${n.port}`;
  let q = 'transport=' + encodeURIComponent(n.transport || 'faketcp-auto');
  const look = n.look || '';
  if (look) q += '&look=' + encodeURIComponent(look);
  if (n.sni) q += '&sni=' + encodeURIComponent(n.sni);
  q += '&hello=browser';
  return `tsubasa://${cred}@${ep}?${q}#${encodeURIComponent(nodeName(n))}`;
}

function parseLink(raw) {
  const s = String(raw || '').trim();
  if (!s.startsWith('tsubasa://')) return null;
  let rest = s.slice('tsubasa://'.length);
  let frag = '';
  let hi = rest.indexOf('#');
  if (hi >= 0) { frag = decodeURIComponent(rest.slice(hi + 1)); rest = rest.slice(0, hi); }
  let qs = '';
  let qi = rest.indexOf('?');
  if (qi >= 0) { qs = rest.slice(qi + 1); rest = rest.slice(0, qi); }
  const ai = rest.lastIndexOf('@');
  if (ai < 0) return null;
  const password = decodeURIComponent(rest.slice(0, ai));
  const ep = rest.slice(ai + 1);
  const ci = ep.lastIndexOf(':');
  if (ci < 0) return null;
  let host = ep.slice(0, ci);
  if (host.startsWith('[') && host.endsWith(']')) host = host.slice(1, -1);
  const port = parseInt(ep.slice(ci + 1), 10);
  if (!host || !(port > 0 && port < 65536)) return null;
  const q = {};
  qs.split('&').filter(Boolean).forEach((pair) => {
    const kv = pair.split('=');
    const k = decodeURIComponent(kv[0]).toLowerCase();
    q[k] = decodeURIComponent(kv.slice(1).join('='));
  });
  const allowed = ['password', 'transport', 'look', 'sni', 'hello', 'via', 'ip', 'also'];
  if (!Object.keys(q).every((k) => allowed.includes(k))) return null;
  const transport = (q.transport || 'udp').toLowerCase();
  if (!['udp', 'faketcp', 'faketcp-auto'].includes(transport)) return null;
  const look = (q.look || '').toLowerCase();
  if (!['', 'quic', 'tls'].includes(look)) return null;
  if (look === 'quic' && !['udp', 'faketcp-auto'].includes(transport)) return null;
  if (look === 'tls' && transport !== 'faketcp') return null;
  const hello = (q.hello || '').toLowerCase();
  if (hello && hello !== 'browser') return null;
  return {
    name: frag || host + ':' + port, server: host, port, password,
    transport, look, sni: q.sni || '',
    via: q.via || '', ip: q.ip || '', also: q.also || '',
  };
}

function tomlEscape(s) {
  return String(s).replace(/\\/g, '\\\\').replace(/"/g, '\\"');
}
function tomlStr(s) { return '"' + tomlEscape(s) + '"'; }
function tomlArr(arr) { return '[' + arr.map(tomlStr).join(', ') + ']'; }

function parseRuleLine(line) {
  const raw = String(line || '').trim();
  if (!raw || raw.startsWith('#')) return null;
  const parts = raw.split(',').map((x) => x.trim());
  if (parts.length < 2) return null;
  const kind = parts[0].toUpperCase();
  const val = parts[1];
  if (kind === 'GEOIP' || kind === 'GEOSITE' || kind === 'MATCH' || kind === 'RULE-SET') return null;
  if (kind === 'DOMAIN-SUFFIX' || kind === 'DOMAIN' || kind === 'DOMAIN-KEYWORD') return { kind, val };
  if (kind === 'IP-CIDR') return { kind: 'cidr', val };
  return null;
}

function convertRule(rule, target) {
  if (!rule) return null;
  if (rule.kind === 'DOMAIN-SUFFIX') return `suffix,${rule.val},${target}`;
  if (rule.kind === 'DOMAIN') return `domain,${rule.val},${target}`;
  if (rule.kind === 'DOMAIN-KEYWORD') return `keyword,${rule.val},${target}`;
  if (rule.kind === 'cidr') {
    if (rule.val.includes(':') && target === 'direct') return null;
    return `cidr,${rule.val},${target}`;
  }
  return null;
}

function targetForGroup(group, names, activeName) {
  if (group.fixed) return group.fixed;
  const sel = state.groupSel[group.name] || 'PROXY';
  if (sel === 'DIRECT') return 'direct';
  if (sel === 'PROXY') return activeName;
  const n = state.nodes.find((x) => x.id === sel);
  return n ? (names.get(n.id) || activeName) : activeName;
}

function buildConfig() {
  const active = activeNode();
  if (!active || !active.server || !active.password) throw new Error('请先添加并选择有效节点（服务器/密码不能为空）');
  const nodes = state.nodes.filter((n) => n.server && n.password);
  if (!nodes.length) throw new Error('没有可用节点');
  const names = uniqueCoreNames(nodes);
  const activeName = names.get(active.id) || nodeName(active);
  const s = state.settings;
  const win = platformInfo.platform === 'windows';
  const proxyMode = win && s.winMode === 'proxy';
  const uris = nodes.map((n) => tomlStr(nodeURI(n)));
  const out = [];
  out.push('nodes = [' + uris.join(', ') + ']');
  out.push('active = ' + tomlStr(activeName));
  out.push('password = ' + tomlStr(active.password));
  if (proxyMode) {
    out.push('socks-listen = "127.0.0.1:1080"');
  } else {
    const last = Math.max(2, Math.min(250, parseInt(s.tunLast, 10) || 2));
    let tunAddr = `10.9.0.${last}/24`;
    if (s.ipv6Mode === 'tunnel') tunAddr += `,fd09::${last.toString(16)}/64`;
    out.push('tun-addr = ' + tomlStr(tunAddr));
    out.push('mode = "adapter"');
    out.push('tun = "yamabiko0"');
    out.push('tun-mtu = 1280');
  }
  out.push('control = "127.0.0.1:9301"');
  if (s.debugLog) out.push('verbose = true');
  const dns = s.ruleMode === 0 ? ['223.5.5.5', '119.29.29.29'] : ['1.1.1.1', '8.8.8.8'];
  out.push('dns = ' + tomlArr(dns));
  if (!proxyMode) out.push('mtu = 1452');
  out.push('paths = ' + Math.max(1, Math.min(4, parseInt(s.paths, 10) || 4)));
  out.push('keepalive = "60s"');
  out.push('reorder-depth = 64');
  out.push('conn-window = "3M"');
  const fecTarget = (() => {
    const v = parseFloat(s.fecTarget);
    return Number.isFinite(v) && v > 0 && v < 1 ? v : 0.0005;
  })();
  out.push('[fec]');
  out.push('enabled = ' + (active.fec ? 'true' : 'false'));
  out.push('gen = 8');
  out.push('harq = true');
  out.push('target = ' + fecTarget);
  out.push('[streams]');
  out.push('tcp = ' + (active.streams ? 'true' : 'false'));
  out.push('udp = false');
  out.push('[route]');
  const ipv6 = ['block', 'direct', 'tunnel'].includes(s.ipv6Mode) ? s.ipv6Mode : 'direct';
  out.push('ipv6 = ' + tomlStr(ipv6));
  out.push('domestic = ' + tomlStr(s.ruleMode === 0 ? 'cn' : 'none'));
  out.push('direct = ' + tomlArr(LAN_CIDRS));
  if (!proxyMode) out.push('split = "client"');
  const rules = [];
  if (s.ruleMode === 2) {
    rules.push('cidr,0.0.0.0/0,direct');
  } else if (s.ruleMode === 1) {
    // global proxy: no rules, unmatched goes active node
  } else {
    for (const g of GROUPS) {
      const target = targetForGroup(g, names, activeName);
      const txt = groupRulesCache[g.file] || '';
      for (const line of txt.split('\n')) {
        const r = parseRuleLine(line);
        const c = convertRule(r, target);
        if (c) rules.push(c);
      }
    }
    for (const line of (state.customRules || '').split('\n')) {
      const raw = line.trim();
      if (!raw || raw.startsWith('#')) continue;
      const parts = raw.split(',').map((x) => x.trim());
      let target = activeName;
      if (parts.length >= 3) {
        const a = parts[parts.length - 1].toUpperCase();
        if (a === 'DIRECT') target = 'direct';
        else if (a === 'REJECT' || a === 'BLOCK') target = 'block';
        else if (a === 'PROXY') target = activeName;
        else {
          const n = state.nodes.find((x) => nodeName(x) === parts[parts.length - 1]);
          if (n) target = names.get(n.id) || activeName;
        }
      }
      const r = parseRuleLine(raw);
      const c = convertRule(r, target);
      if (c) rules.push(c);
    }
    if (s.ruleMode === 0) {
      const userVals = rules.map((r) => (r.split(',')[1] || '').toLowerCase());
      for (const suffix of BUILTIN_DIRECT) {
        if (!userVals.some((v) => v === suffix || v.endsWith('.' + suffix))) {
          rules.push('suffix,' + suffix + ',direct');
        }
      }
    }
  }
  const seen = new Set();
  const uniq = rules.filter((r) => { if (seen.has(r)) return false; seen.add(r); return true; });
  if (uniq.length) out.push('rules = [' + uniq.map(tomlStr).join(', ') + ']');
  return out.join('\n') + '\n';
}

async function loadGroupRules() {
  for (const g of GROUPS) {
    if (groupRulesCache[g.file] != null) continue;
    try {
      const res = await bridge('readAsset', 'rules/groups/' + g.file);
      groupRulesCache[g.file] = res || '';
    } catch (_) { groupRulesCache[g.file] = ''; }
  }
}

function renderHome() {
  const n = activeNode();
  $('homeNode').textContent = n ? nodeName(n) : '未选择';
  $('homeStatus').textContent = connected ? '已连接' : '未连接';
  $('homeStatus').className = 'value ' + (connected ? 'green' : 'muted');
  $('btnToggle').textContent = connected ? '断开' : '连接';
  $('btnToggle').className = 'btn block ' + (connected ? '' : 'primary');
  $('homeRtt').textContent = lastStatus && lastStatus.stats && lastStatus.stats.rtt_ms > 0
    ? Math.round(lastStatus.stats.rtt_ms) + ' ms' : '—';
  $('homeLoss').textContent = lastStatus && lastStatus.stats && lastStatus.stats.loss_pct != null
    ? Number(lastStatus.stats.loss_pct).toFixed(1) + '%' : '—';
  if (lastStatus && lastStatus.stats) {
    const up = lastStatus.stats.bytes_up || 0, down = lastStatus.stats.bytes_down || 0;
    $('homeTraffic').textContent = '↑ ' + fmtBytes(up) + '  ↓ ' + fmtBytes(down);
    if (lastBytes) {
      const dt = Math.max((Date.now() - lastBytes.at) / 1000, 0.2);
      speedText = '↑ ' + fmtBytes(Math.max(0, up - lastBytes.up) / dt) + '/s  ↓ ' + fmtBytes(Math.max(0, down - lastBytes.down) / dt) + '/s';
    }
    lastBytes = { up, down, at: Date.now() };
  } else {
    $('homeTraffic').textContent = '↑ 0 B  ↓ 0 B';
    speedText = '↑ 0 B/s  ↓ 0 B/s';
  }
  $('homeSpeed').textContent = connected ? speedText : '↑ 0 B/s  ↓ 0 B/s';
  const configured = Math.max(1, Math.min(4, parseInt(state.settings.paths, 10) || 4));
  $('pathsCfg').textContent = '配置 ' + configured + ' 条';
  const live = (connected && lastStatus && Array.isArray(lastStatus.paths)) ? lastStatus.paths : [];
  const box = $('pathList');
  box.innerHTML = '';
  for (let i = 0; i < configured; i++) {
    const p = live[i];
    const active = p ? (p.active || (p.selected === true)) : (i === 0 && connected);
    const dead = p ? !!p.dead : false;
    const rtt = p && p.rtt_ms ? p.rtt_ms + ' ms' : (i === 0 && connected && lastStatus && lastStatus.stats && lastStatus.stats.rtt_ms ? Math.round(lastStatus.stats.rtt_ms) + ' ms' : '—');
    const sent = p ? (p.sent || 0) : 0, recv = p ? (p.received || 0) : 0;
    const share = live.length ? Math.min(100, Math.round((sent + recv) / Math.max(1, live.slice(0, configured).reduce((a, x) => a + (x.sent || 0) + (x.received || 0), 0)) * 100)) : 0;
    const loss = p && p.loss != null ? Math.round(p.loss * 100) : 0;
    const row = document.createElement('div');
    row.className = 'path-row';
    row.innerHTML = `<span>${i + 1}</span><span class="dot ${dead ? 'dead' : (active ? 'on' : '')}"></span>`
      + `<span class="${active ? '' : 'muted'}">${dead ? '断开' : (active ? '活跃' : '待命')}</span>`
      + `<span class="bar"><i style="width:${share}%"></i></span>`
      + `<span class="mono small">${rtt}</span><span class="mono small muted">${connected && p ? share + '|' + loss : '—|—'}</span>`;
    box.appendChild(row);
  }
}

function fmtBytes(v) {
  v = Number(v) || 0;
  if (v < 1024) return v.toFixed(0) + ' B';
  if (v < 1024 * 1024) return (v / 1024).toFixed(1) + ' KB';
  if (v < 1024 * 1024 * 1024) return (v / 1024 / 1024).toFixed(2) + ' MB';
  return (v / 1024 / 1024 / 1024).toFixed(2) + ' GB';
}

function renderNodes() {
  const box = $('nodeList');
  box.innerHTML = '';
  if (!state.nodes.length) {
    box.innerHTML = '<div class="card muted">还没有节点，点击右上角「添加节点」或「导入链接」。</div>';
    return;
  }
  state.nodes.forEach((n) => {
    const card = document.createElement('div');
    card.className = 'node-card' + (n.id === state.activeId ? ' active' : '');
    const meta = `${n.server || '未填服务器'}:${n.port || ''} · ${n.transport || 'faketcp-auto'} · look=${n.look || '关'}`
      + (n.sni ? ' · sni=' + n.sni : ' · sni=自动');
    card.innerHTML = `<div class="row between"><div><div class="name">${esc(nodeName(n))}${n.id === state.activeId ? ' <span class="small green">当前</span>' : ''}</div>`
      + `<div class="meta">${esc(meta)}</div></div><div class="row">`
      + `<button class="btn sm ghost" data-act="edit">编辑</button>`
      + `<button class="btn sm danger" data-act="del">删除</button></div></div>`;
    card.addEventListener('click', (ev) => {
      if (ev.target && ev.target.dataset && ev.target.dataset.act) return;
      state.activeId = n.id;
      saveState();
      renderAll();
      if (connected) restartCore();
    });
    card.querySelector('[data-act="edit"]').addEventListener('click', (ev) => { ev.stopPropagation(); openNodeModal(n.id); });
    card.querySelector('[data-act="del"]').addEventListener('click', async (ev) => {
      ev.stopPropagation();
      if (!(await askConfirm(`删除节点「${nodeName(n)}」？`))) return;
      state.nodes = state.nodes.filter((x) => x.id !== n.id);
      if (state.activeId === n.id) state.activeId = state.nodes[0] ? state.nodes[0].id : null;
      if (!state.nodes.length) { state.nodes.push(defaultNode()); state.activeId = state.nodes[0].id; }
      saveState(); renderAll();
      if (connected) restartCore();
    });
    box.appendChild(card);
  });
}

function renderGroups() {
  const box = $('groupList');
  box.innerHTML = '';
  const n = activeNode();
  GROUPS.forEach((g) => {
    const row = document.createElement('div');
    row.className = 'list-row';
    const label = document.createElement('div');
    label.innerHTML = `<div>${esc(g.name)}</div><div class="small muted">${esc(g.file)}</div>`;
    row.appendChild(label);
    if (g.fixed) {
      const val = document.createElement('span');
      val.className = 'value ' + (g.fixed === 'direct' ? 'green' : 'red');
      val.textContent = g.fixed === 'direct' ? '直连' : '拦截';
      row.appendChild(val);
    } else {
      const sel = document.createElement('select');
      sel.style.maxWidth = '48%';
      const opts = [['PROXY', '跟随首页节点'], ['DIRECT', '直连']];
      state.nodes.forEach((node) => opts.push([node.id, nodeName(node)]));
      opts.forEach(([v, t]) => {
        const o = document.createElement('option'); o.value = v; o.textContent = t; sel.appendChild(o);
      });
      sel.value = state.groupSel[g.name] || 'PROXY';
      sel.addEventListener('change', () => {
        state.groupSel[g.name] = sel.value; saveState();
        if (connected) restartCore();
      });
      row.appendChild(sel);
    }
    box.appendChild(row);
  });
}

function renderRules() {
  $('rulesModeText').textContent = ['自动分流', '全局代理', '全局直连'][state.settings.ruleMode] || '自动分流';
  document.querySelectorAll('#ruleModeSeg button').forEach((b) => {
    b.classList.toggle('on', Number(b.dataset.v) === state.settings.ruleMode);
  });
  $('customRules').value = state.customRules || '';
  const info = [];
  for (const g of GROUPS) {
    const count = (groupRulesCache[g.file] || '').split('\n').filter((l) => parseRuleLine(l)).length;
    info.push(`${g.name}：${count} 条`);
  }
  $('builtinRulesInfo').textContent = info.join(' · ');
}

function renderSettings() {
  const s = state.settings;
  const win = platformInfo.platform === 'windows';
  document.querySelectorAll('.win-only-field').forEach((el) => el.classList.toggle('hidden', !win));
  $('setWinMode').value = s.winMode || 'proxy';
  $('setIpv6').value = ['direct', 'block', 'tunnel'].includes(s.ipv6Mode) ? s.ipv6Mode : 'direct';
  $('setPaths').value = Math.max(1, Math.min(4, parseInt(s.paths, 10) || 4));
  $('setTunLast').value = s.tunLast;
  $('setFecTarget').value = s.fecTarget || '0.0005';
  $('setDebug').checked = !!s.debugLog;
  $('coreVersion').textContent = coreVersion || '—';
  $('configDir').textContent = platformInfo.configDir || '—';
}

function renderAll() {
  renderHome(); renderNodes(); renderGroups(); renderRules(); renderSettings();
}

function openNodeModal(id) {
  editingNodeId = id || null;
  const n = id ? state.nodes.find((x) => x.id === id) : defaultNode();
  $('nodeModalTitle').textContent = id ? '编辑节点' : '添加节点';
  $('ndName').value = n.name || '';
  $('ndServer').value = n.server || '';
  $('ndPort').value = n.port || 15300;
  $('ndPassword').value = n.password || '';
  $('ndFec').checked = n.fec !== false;
  $('ndStreams').checked = n.streams !== false;
  $('ndTransport').value = n.transport || 'faketcp-auto';
  $('ndLook').value = n.look || '';
  fillSniSelect($('ndSni'), n.sni || '');
  $('ndMsg').textContent = '';
  $('btnCopyShare').classList.toggle('hidden', !id);
  $('nodeModal').classList.remove('hidden');
}
function fillSniSelect(sel, val) {
  sel.innerHTML = '';
  const add = (v, t) => { const o = document.createElement('option'); o.value = v; o.textContent = t; sel.appendChild(o); };
  add('', '自动');
  BUILTIN_SNIS.forEach((d) => add(d, d));
  add('__custom__', '自定义…');
  if (val && !BUILTIN_SNIS.includes(val)) {
    sel.value = '__custom__';
    $('ndSniCustom').value = val;
    $('ndSniCustomRow').classList.remove('hidden');
  } else {
    sel.value = val || '';
    $('ndSniCustom').value = '';
    $('ndSniCustomRow').classList.add('hidden');
  }
}
function closeNodeModal() { $('nodeModal').classList.add('hidden'); }
function saveNodeModal() {
  const name = $('ndName').value.trim();
  let server = $('ndServer').value.trim().replace(/^\[|\]$/g, '');
  const port = parseInt($('ndPort').value, 10);
  const password = $('ndPassword').value;
  const transport = $('ndTransport').value;
  const look = $('ndLook').value;
  const sniRaw = $('ndSni').value;
  const sni = sniRaw === '__custom__' ? $('ndSniCustom').value.trim() : sniRaw;
  if (!name) { $('ndMsg').textContent = '节点名不能为空'; return; }
  if (!server) { $('ndMsg').textContent = '服务器不能为空'; return; }
  if (!(port > 0 && port < 65536)) { $('ndMsg').textContent = '端口必须是 1-65535'; return; }
  if (!password) { $('ndMsg').textContent = '密码不能为空'; return; }
  if (look === 'quic' && !['udp', 'faketcp-auto'].includes(transport)) { $('ndMsg').textContent = 'look=quic 只能配合 udp/faketcp-auto'; return; }
  if (look === 'tls' && transport !== 'faketcp') { $('ndMsg').textContent = 'look=tls 只能配合 faketcp'; return; }
  if (sni && ['www.google.com', 'google.com', 'www.youtube.com', 'youtube.com', 'www.facebook.com', 'facebook.com'].includes(sni.toLowerCase())) {
    $('ndMsg').textContent = '不要使用 google/youtube/facebook 作为 sni'; return;
  }
  const data = {
    name, server, port, password, transport, look, sni,
    fec: $('ndFec').checked, streams: $('ndStreams').checked,
  };
  if (editingNodeId) {
    const n = state.nodes.find((x) => x.id === editingNodeId);
    if (n) Object.assign(n, data);
  } else {
    const n = Object.assign(defaultNode(), data);
    state.nodes.push(n);
    if (!state.activeId) state.activeId = n.id;
  }
  saveState(); closeNodeModal(); renderAll();
  if (connected) restartCore();
}

function openImportModal() {
  $('importLinks').value = '';
  $('importMsg').textContent = '';
  $('importModal').classList.remove('hidden');
}
function closeImportModal() { $('importModal').classList.add('hidden'); }
function confirmImport() {
  const lines = $('importLinks').value.split(/\r?\n/).map((x) => x.trim()).filter(Boolean);
  if (!lines.length) { $('importMsg').textContent = '请粘贴链接'; return; }
  let added = 0;
  for (const line of lines) {
    const p = parseLink(line);
    if (!p) { $('importMsg').textContent = '链接格式不对或包含旧字段：' + line.slice(0, 60); continue; }
    const n = Object.assign(defaultNode(), {
      name: p.name, server: p.server, port: p.port, password: p.password,
      transport: p.transport, look: p.look, sni: p.sni,
      fec: true, streams: true,
    });
    state.nodes.push(n);
    if (!state.activeId) state.activeId = n.id;
    added++;
  }
  if (added) {
    saveState(); closeImportModal(); renderAll();
    toast(`已导入 ${added} 个节点`);
  }
}

function askConfirm(text) {
  return new Promise((resolve) => {
    confirmResolve = resolve;
    $('confirmText').textContent = text;
    $('confirmModal').classList.remove('hidden');
  });
}
function closeConfirm(v) {
  $('confirmModal').classList.add('hidden');
  if (confirmResolve) { const r = confirmResolve; confirmResolve = null; r(v); }
}

async function refreshStatus() {
  try {
    const st = await bridge('status');
    if (st && st.offline) {
      connected = false; lastStatus = null;
    } else if (st) {
      connected = !!st.running || !st.offline;
      lastStatus = st;
      if (st.version) coreVersion = st.version;
      if (st.active) {
        const found = state.nodes.find((n) => nodeName(n) === st.active);
        if (found && found.id !== state.activeId) { state.activeId = found.id; saveState(); }
      }
    }
  } catch (_) {
    connected = false; lastStatus = null;
  }
  renderHome();
}
async function refreshLogs() {
  try {
    const text = await bridge('logs');
    const lines = (text || '').split('\n').filter(Boolean);
    const tail = lines.slice(-3).join('\n') || '暂无日志';
    $('homeLogs').textContent = tail;
    if (currentPage === 'logs') {
      $('fullLogs').textContent = lines.slice(-500).join('\n') || '暂无日志';
      $('fullLogs').scrollTop = $('fullLogs').scrollHeight;
    }
  } catch (_) {}
}

async function startCore() {
  if (busy) return;
  const n = activeNode();
  if (!n) { toast('请先添加节点', true); return; }
  busy = true;
  $('btnToggle').disabled = true;
  try {
    const config = buildConfig();
    const last = Math.max(2, Math.min(250, parseInt(state.settings.tunLast, 10) || 2));
    const opts = {
      mode: platformInfo.platform === 'windows' && state.settings.winMode === 'proxy' ? 'proxy' : 'adapter',
      tunLast: last,
      dns: state.settings.ruleMode === 0 ? ['223.5.5.5', '119.29.29.29'] : ['1.1.1.1', '8.8.8.8'],
      mtu: 1280,
      ipv6Tunnel: state.settings.ipv6Mode === 'tunnel',
    };
    const r = await bridge('start', config, JSON.stringify(opts));
    if (!r || !r.ok) throw new Error((r && r.error) || '启动失败');
    connected = true;
    toast('已连接');
    await new Promise((res) => setTimeout(res, 800));
    await refreshStatus();
  } catch (e) {
    toast('连接失败：' + e.message, true);
    connected = false;
  }
  busy = false;
  $('btnToggle').disabled = false;
  renderHome();
}
async function stopCore() {
  if (busy) return;
  busy = true;
  $('btnToggle').disabled = true;
  try {
    await bridge('stop');
  } catch (_) {}
  connected = false; lastStatus = null; lastBytes = null;
  busy = false;
  $('btnToggle').disabled = false;
  renderHome();
  toast('已断开');
}
async function restartCore() {
  if (!connected || busy) return;
  await stopCore();
  await startCore();
}
async function toggleCore() {
  if (connected) await stopCore(); else await startCore();
}

function navigate(page) {
  currentPage = page;
  document.querySelectorAll('.page').forEach((p) => p.classList.toggle('active', p.id === 'page-' + page));
  document.querySelectorAll('.sidebar button[data-page], .tabbar button[data-page]').forEach((b) => {
    b.classList.toggle('on', b.dataset.page === page);
  });
  if (page === 'logs') refreshLogs();
  if (page === 'rules') renderRules();
  if (page === 'settings') renderSettings();
}

function wire() {
  document.querySelectorAll('.sidebar button[data-page], .tabbar button[data-page]').forEach((b) => {
    b.addEventListener('click', () => navigate(b.dataset.page));
  });
  $('btnTopLogs').addEventListener('click', () => navigate('logs'));
  $('btnHomeLogs').addEventListener('click', () => navigate('logs'));
  $('btnLogsBack').addEventListener('click', () => navigate('home'));
  $('btnGroupsRules').addEventListener('click', () => navigate('rules'));
  $('btnRulesBack').addEventListener('click', () => navigate('groups'));
  $('btnAddNode').addEventListener('click', () => openNodeModal(null));
  $('btnImportNode').addEventListener('click', openImportModal);
  $('btnCloseNode').addEventListener('click', closeNodeModal);
  $('btnCancelNode').addEventListener('click', closeNodeModal);
  $('btnSaveNode').addEventListener('click', saveNodeModal);
  $('ndSni').addEventListener('change', () => {
    const custom = $('ndSni').value === '__custom__';
    $('ndSniCustomRow').classList.toggle('hidden', !custom);
    if (custom) $('ndSniCustom').focus();
  });
  $('btnCopyShare').addEventListener('click', async () => {
    const name = $('ndName').value.trim() || 'node';
    const host = $('ndServer').value.trim().replace(/^\[|\]$/g, '');
    const port = parseInt($('ndPort').value, 10) || 15300;
    const password = $('ndPassword').value;
    const transport = $('ndTransport').value;
    const look = $('ndLook').value;
    const sniRaw = $('ndSni').value;
    const sni = sniRaw === '__custom__' ? $('ndSniCustom').value.trim() : sniRaw;
    const n = { name, server: host, port, password, transport, look, sni };
    const link = nodeURI(n);
    try { await navigator.clipboard.writeText(link); toast('分享链接已复制'); }
    catch (_) { $('ndMsg').textContent = link; }
  });
  $('btnCloseImport').addEventListener('click', closeImportModal);
  $('btnCancelImport').addEventListener('click', closeImportModal);
  $('btnConfirmImport').addEventListener('click', confirmImport);
  $('btnConfirmNo').addEventListener('click', () => closeConfirm(false));
  $('btnConfirmYes').addEventListener('click', () => closeConfirm(true));
  $('btnToggle').addEventListener('click', toggleCore);
  document.querySelectorAll('#ruleModeSeg button').forEach((b) => {
    b.addEventListener('click', () => {
      state.settings.ruleMode = Number(b.dataset.v);
      saveState(); renderRules(); renderHome();
      if (connected) restartCore();
    });
  });
  $('btnSaveRules').addEventListener('click', () => {
    state.customRules = $('customRules').value;
    saveState(); renderRules();
    toast('规则已保存');
    if (connected) restartCore();
  });
  $('btnSaveSettings').addEventListener('click', () => {
    const s = state.settings;
    s.winMode = $('setWinMode').value;
    s.ipv6Mode = $('setIpv6').value;
    s.paths = Math.max(1, Math.min(4, parseInt($('setPaths').value, 10) || 4));
    s.tunLast = Math.max(2, Math.min(250, parseInt($('setTunLast').value, 10) || 2));
    s.fecTarget = $('setFecTarget').value.trim() || '0.0005';
    s.debugLog = $('setDebug').checked;
    saveState(); renderSettings(); renderHome();
    toast('设置已保存');
    if (connected) restartCore();
  });
  $('btnLogsRefresh').addEventListener('click', refreshLogs);
  $('btnLogsCopy').addEventListener('click', async () => {
    try { await navigator.clipboard.writeText($('fullLogs').textContent || ''); toast('日志已复制'); }
    catch (_) { toast('复制失败', true); }
  });
  $('nodeModal').addEventListener('click', (e) => { if (e.target === $('nodeModal')) closeNodeModal(); });
  $('importModal').addEventListener('click', (e) => { if (e.target === $('importModal')) closeImportModal(); });
  $('confirmModal').addEventListener('click', (e) => { if (e.target === $('confirmModal')) closeConfirm(false); });
  $('rowActiveNode').addEventListener('click', () => navigate('nodes'));
}

async function init() {
  try {
    platformInfo = await bridge('platform');
  } catch (_) {}
  document.body.classList.toggle('windows', platformInfo.platform === 'windows');
  const brand = platformInfo.platform === 'windows' ? 'Yamabiko' : 'TsuXray';
  $('brandName').textContent = brand;
  $('topTitle').textContent = brand;
  try { coreVersion = (await bridge('version')) || ''; } catch (_) {}
  loadState();
  await loadGroupRules();
  wire();
  renderAll();
  refreshStatus();
  refreshLogs();
  statusTimer = setInterval(refreshStatus, 2000);
  logTimer = setInterval(refreshLogs, 2000);
}

window.addEventListener('DOMContentLoaded', init);
