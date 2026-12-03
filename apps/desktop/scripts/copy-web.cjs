// apps/web/dist -> apps/desktop/app (pakete girecek içerik). Web, `--base=./` ile derlenmiş olmalı (file:// için).
const fs = require('node:fs');
const path = require('node:path');

const src = process.env.SONAR_WEB_DIST || path.resolve(__dirname, '../../web/dist');
const dst = path.resolve(__dirname, '../app');

const indexPath = path.join(src, 'index.html');
if (!fs.existsSync(indexPath)) {
  console.error(`Web derlemesi yok (${indexPath}). Önce: cd apps/web && npm ci && npm run build -- --base=./`);
  process.exit(1);
}
const html = fs.readFileSync(indexPath, 'utf8');
if (/(?:src|href)="\/(?!\/)/.test(html)) {
  console.error('index.html mutlak yol (/assets/...) içeriyor; file:// ile açılmaz. Web `npm run build -- --base=./` ile derlenmeli.');
  process.exit(1);
}
fs.rmSync(dst, { recursive: true, force: true });
fs.cpSync(src, dst, { recursive: true });
console.log(`web kopyalandı: ${src} -> ${dst}`);
