'use strict';
const path = require('path');
const fs = require('fs');
const { execFileSync } = require('child_process');
const packager = require('@electron/packager');

async function main() {
  const root = __dirname;
  const out = path.join(root, 'dist');
  fs.mkdirSync(out, { recursive: true });
  const appPaths = await packager({
    dir: root,
    name: 'Yamabiko',
    platform: 'win32',
    arch: 'x64',
    out,
    overwrite: true,
    electronZipDir: process.env.ELECTRON_ZIP_DIR || (fs.existsSync('/tmp/tools/electron-v33.2.0-win32-x64.zip') ? '/tmp/tools' : undefined),
    appVersion: '0.4.6',
    ignore: [/^\/dist($|\/)/, /^\/build-win\.js$/, /^\/node_modules($|\/)/],
    extraResource: [path.join(root, 'resources')],
    win32metadata: {
      CompanyName: 'ryty1 (unofficial build)',
      FileDescription: 'Yamabiko Windows client (tsubasa 313.71 changed core)',
      ProductName: 'Yamabiko',
    },
  });
  console.log('packaged:', appPaths);
  const dir = appPaths[0];
  const zip = path.join(root, 'dist', 'Yamabiko-0.4.6-windows-x64.zip');
  try { fs.unlinkSync(zip); } catch (_) {}
  execFileSync('zip', ['-qr', zip, path.basename(dir)], { cwd: out });
  console.log('zip:', zip);
}
main().catch((e) => { console.error(e); process.exit(1); });
