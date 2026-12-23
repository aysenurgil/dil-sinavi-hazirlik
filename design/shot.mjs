// Photographs artboards so the design can be checked by eye.
// Usage: CHROME=<chrome-headless-shell> node design/shot.mjs <outDir> <name> [name...]
import fs from 'node:fs'; import path from 'node:path'; import { spawnSync } from 'node:child_process';
import { here, screen } from './render.mjs';
const [out, ...names] = process.argv.slice(2), boards = JSON.parse(fs.readFileSync(path.join(here, 'project/canvas.json'))).boards;
for (const n of names) {
  const b = boards[`${n}.dc.html`], { css, body } = screen(n), png = path.join(out, `${n}.png`); fs.rmSync(png, { force: true });
  fs.writeFileSync(path.join(out, `${n}.html`), `<!doctype html><meta charset=utf-8><style>${css}*{animation:none!important}</style>${body}`);
  // Single-process mode can exit non-zero after writing a good image, so the file itself is the test.
  spawnSync(process.env.CHROME, ['--no-sandbox', '--disable-gpu', '--single-process', '--allow-file-access-from-files', '--hide-scrollbars', `--window-size=${b.w},${b.h}`, `--screenshot=${png}`, `file://${out}/${n}.html`], { stdio: 'ignore', timeout: 25000 });
  console.log(n, fs.existsSync(png) ? 'ok' : 'FAILED');
}
