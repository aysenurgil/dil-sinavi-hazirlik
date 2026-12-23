// Builds the two presentation boards: finished screens placed inside device frames.
import fs from 'node:fs'; import path from 'node:path'; import { here, screen } from './render.mjs';
const still = n => screen(n).body.replace(/;?animation:[^;"]*/g, '').replace(/<(\/?)h1/g, '<$1div').replace(/<button/g, '<button tabindex="-1"');
const css = 'body{margin:0}button{font-family:inherit}a{color:#1E6EF4}a:hover{color:#0E4FB8}';
const FRAME = 'background:#05070A;box-shadow:inset 0 0 0 1.5px #3A4048,0 0 0 3px #AEB6BF,0 0 0 4px #7C858F,0 50px 90px rgba(25,55,100,.3),0 14px 30px rgba(25,55,100,.2)';
const device = (n, w, h, r, island) => `<div style="position:relative;flex:none;width:${w + 22}px;height:${h + 22}px;box-sizing:border-box;padding:11px;border-radius:${r + 11}px;${FRAME}"><div style="position:relative;width:${w}px;height:${h}px;border-radius:${r}px;overflow:hidden">${still(n)}${island ? '<div style="position:absolute;top:11px;left:50%;width:118px;height:34px;margin-left:-59px;border-radius:17px;background:#05070A"></div>' : ''}</div></div>`;
const ice = /<svg viewBox="0 0 400 860"[\s\S]*?<\/svg>/.exec(screen('Main').body)[0].replace(/;?animation:[^;"]*/g, '').replace('blur(24px)', 'blur(70px)');
const vars = /style="(--bg[^"]*?);position:relative/.exec(screen('Main').body)[1];
const logo = /<svg width="64"[\s\S]*?<\/svg>/.exec(screen('iOSBaslangic').body)[0].replace('width="64" height="64"', 'width="92" height="92"');
const board = (file, title, h, head, devices) => fs.writeFileSync(path.join(here, `project/${file}.dc.html`), `<!doctype html>
<html lang="tr">
<head>
<meta charset="utf-8">
<title>${title}</title>
<script src="./support.js"></script>
</head>
<body>
<x-dc>
<helmet>
<style>
${css}
</style>
</helmet>
<div style="${vars};position:relative;width:2760px;height:${h}px;overflow:hidden;box-sizing:border-box;background:var(--bg);color:var(--ink);font-family:-apple-system,'SF Pro Display',system-ui,sans-serif">${ice}
<div style="position:relative;height:100%;box-sizing:border-box;padding:90px 100px;display:flex;flex-direction:column;justify-content:space-between">${head}<div style="display:flex;justify-content:space-between;align-items:center">${devices}</div></div></div>
</x-dc>
<script type="text/x-dc" data-dc-script data-props='{"$preview":{"width":2760,"height":${h}}}'>
class Component extends DCLogic {
  renderVals() { return {}; }
}
</script>
</body>
</html>
`);
const P = n => device(n, 390, 844, 48, true);
board('Mockup', 'Dil Sınavı Hazırlık mockup, telefon', 1270, `<div style="display:flex;align-items:center;gap:26px">${logo}<h1 style="margin:0;font-weight:700;font-size:84px;line-height:1;letter-spacing:-.04em">Dil Sınavı Hazırlık</h1><p style="margin:0 0 0 auto;font-size:34px;letter-spacing:-.02em;color:var(--ink2)">Sınavının kelimeleri, kalıcı olarak.</p></div>`, ['Main', 'iOSKart', 'iOSKartArka', 'iOSIstatistik', 'KoyuHome'].map(P).join(''));
board('MockupKatlanir', 'Dil Sınavı Hazırlık mockup, katlanır telefon', 1130, `<div style="display:flex;align-items:baseline;gap:26px"><h1 style="margin:0;font-weight:700;font-size:60px;line-height:1;letter-spacing:-.035em">Açınca iki sayfa</h1><p style="margin:0;font-size:30px;letter-spacing:-.02em;color:var(--ink2)">iPhone Duo, açık ve kapalı</p></div>`, device('DuoIcHome', 951, 669, 40) + device('DuoDisKart', 466, 678, 40) + device('DuoIcKartArka', 951, 669, 40));
