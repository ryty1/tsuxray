'use strict';

const { app, BrowserWindow, ipcMain, Menu } = require('electron');
const { spawn, execFile } = require('child_process');
const fs = require('fs');
const path = require('path');
const http = require('http');

let win = null;
let coreProc = null;
let coreVersion = '';

function userDir() { return app.getPath('userData'); }
function cfgPath() { return path.join(userDir(), 'yamabiko.toml'); }
function logPath() { return path.join(userDir(), 'yamabiko.log'); }

function findCore() {
  const cands = [
    path.join(process.resourcesPath || '', 'yamabiko.exe'),
    path.join(process.resourcesPath || '', 'resources', 'yamabiko.exe'),
    path.join(__dirname, 'resources', 'yamabiko.exe'),
    path.join(__dirname, 'resources', 'yamabiko.exe'),
  ];
  for (const c of cands) { try { if (c && fs.existsSync(c)) return c; } catch (_) {} }
  return cands[0];
}

function readTail(file, max = 200000) {
  try {
    const st = fs.statSync(file);
    const size = Math.min(st.size, max);
    const fd = fs.openSync(file, 'r');
    const buf = Buffer.alloc(size);
    fs.readSync(fd, buf, 0, size, st.size - size);
    fs.closeSync(fd);
    return buf.toString('utf8');
  } catch (_) { return ''; }
}

function httpGet(pathname) {
  return new Promise((resolve, reject) => {
    const req = http.get({ host: '127.0.0.1', port: 9301, path: pathname, timeout: 1200 }, (res) => {
      let b = '';
      res.on('data', (d) => { b += d; });
      res.on('end', () => resolve({ status: res.statusCode, body: b }));
    });
    req.on('error', reject);
    req.on('timeout', () => req.destroy(new Error('timeout')));
  });
}

async function coreVersionOnce() {
  if (coreVersion) return coreVersion;
  const exe = findCore();
  if (!fs.existsSync(exe)) return '';
  try {
    const out = await new Promise((resolve, reject) => {
      execFile(exe, ['-version'], { timeout: 5000 }, (err, stdout, stderr) => {
        if (err) reject(err); else resolve((stdout || '') + (stderr || ''));
      });
    });
    coreVersion = String(out).split(/\r?\n/)[0].trim();
  } catch (_) { coreVersion = ''; }
  return coreVersion;
}

async function stopCore() {
  if (!coreProc) return { ok: true };
  const p = coreProc;
  coreProc = null;
  try { p.kill(); } catch (_) {}
  await new Promise((r) => setTimeout(r, 400));
  if (p.exitCode === null) { try { p.kill('SIGKILL'); } catch (_) {} }
  return { ok: true };
}

async function startCore(config, optsJson) {
  await stopCore();
  try {
    fs.mkdirSync(userDir(), { recursive: true });
    fs.writeFileSync(cfgPath(), config, 'utf8');
  } catch (e) { return { ok: false, error: '写入配置失败：' + e.message }; }
  const exe = findCore();
  if (!fs.existsSync(exe)) return { ok: false, error: '找不到核心：' + exe };
  const opts = (() => { try { return JSON.parse(optsJson || '{}'); } catch (_) { return {}; } })();
  const log = fs.createWriteStream(logPath(), { flags: 'a' });
  log.write(`\n[${new Date().toISOString()}] start ${exe} -config ${cfgPath()} mode=${opts.mode || ''}\n`);
  try {
    const p = spawn(exe, ['-config', cfgPath()], { cwd: userDir(), windowsHide: true });
    coreProc = p;
    p.stdout.on('data', (d) => log.write(d));
    p.stderr.on('data', (d) => log.write(d));
    p.on('exit', (code, sig) => {
      log.write(`[${new Date().toISOString()}] exit code=${code} sig=${sig}\n`);
      if (coreProc === p) coreProc = null;
    });
    p.on('error', (err) => { log.write(`[spawn error] ${err.message}\n`); });
  } catch (e) {
    return { ok: false, error: '启动核心失败：' + e.message };
  }
  await new Promise((r) => setTimeout(r, 1800));
  if (!coreProc || coreProc.exitCode !== null) {
    const tail = readTail(logPath()).split(/\r?\n/).slice(-15).join('\n');
    return { ok: false, error: '核心启动失败（TUN 模式需要管理员权限并带 wintun.dll；可改用本地代理模式）\n' + tail };
  }
  return { ok: true };
}

async function coreStatus() {
  const running = !!(coreProc && coreProc.exitCode === null);
  if (!running) return { offline: true, running: false, version: coreVersion };
  try {
    const r = await httpGet('/status');
    const j = JSON.parse(r.body);
    j.running = true;
    j.offline = false;
    if (!j.version && coreVersion) j.version = coreVersion;
    return j;
  } catch (e) {
    return { running: true, offline: false, active: null, version: coreVersion, error: String(e.message || e) };
  }
}

function handle(method, args) {
  switch (method) {
    case 'platform':
      return { platform: 'windows', version: '0.4.6', configDir: userDir() };
    case 'readAsset': {
      const rel = String(args[0] || '').replace(/^\/+/, '');
      const base = path.join(__dirname, 'ui');
      const file = path.normalize(path.join(base, rel));
      if (!file.startsWith(base)) return '';
      try { return fs.readFileSync(file, 'utf8'); } catch (_) { return ''; }
    }
    case 'version': return coreVersion;
    case 'start': return startCore(String(args[0] || ''), String(args[1] || '{}'));
    case 'stop': return stopCore();
    case 'status': return coreStatus();
    case 'logs': return readTail(logPath());
    case 'control': {
      const m = String(args[0] || 'GET').toUpperCase();
      const target = String(args[1] || '/status');
      if (m !== 'GET') return { status: 501, body: '仅支持 GET 控制查询，切换节点请重启核心' };
      return httpGet(target).then((r) => ({ status: r.status, body: r.body })).catch((e) => ({ status: 502, body: String(e.message || e) }));
    }
    default:
      return { error: 'unknown method ' + method };
  }
}

function createWindow() {
  win = new BrowserWindow({
    width: 1180, height: 800, minWidth: 900, minHeight: 620,
    backgroundColor: '#0b1220', title: 'Yamabiko',
    webPreferences: {
      preload: path.join(__dirname, 'preload.js'),
      contextIsolation: true, nodeIntegration: false,
    },
  });
  Menu.setApplicationMenu(Menu.buildFromTemplate([
    { label: 'Yamabiko', submenu: [
      { label: '重新加载', role: 'reload' },
      { type: 'separator' },
      { label: '退出', role: 'quit' },
    ] },
    { label: '编辑', submenu: [{ role: 'copy' }, { role: 'paste' }, { role: 'selectAll' }] },
  ]));
  win.loadFile(path.join(__dirname, 'ui', 'index.html'));
  win.on('closed', () => { win = null; });
}

ipcMain.handle('bridge', async (_ev, method, argsJson) => {
  let args = [];
  try { args = JSON.parse(argsJson || '[]'); } catch (_) {}
  try {
    const res = await handle(method, args);
    return JSON.stringify(res);
  } catch (e) {
    return JSON.stringify({ error: String((e && e.message) || e) });
  }
});

app.whenReady().then(() => {
  coreVersionOnce().catch(() => {});
  createWindow();
});
app.on('window-all-closed', () => { app.quit(); });
app.on('before-quit', () => { stopCore().catch(() => {}); });
