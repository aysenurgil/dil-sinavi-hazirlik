// Resolves an artboard's template to static markup, without the canvas runtime.
import fs from 'node:fs'; import path from 'node:path';
export const here = path.dirname(new URL(import.meta.url).pathname);
globalThis.DCLogic = class { constructor() { this.props = {}; } setState() {} };
const get = (scope, p) => p === 'true' ? true : p === 'false' ? false : p.trim().split('.').reduce((o, k) => o?.[k], scope);
function render(t, scope) {
  let res = '', i = 0; const re = /<sc-(if|for)\b([^>]*)>/g;
  while (true) {
    re.lastIndex = i; const m = re.exec(t); const fill = s => s.replace(/ on[A-Z]\w*="\{\{[^}]*\}\}"/g, '').replace(/\{\{([^}]*)\}\}/g, (_, p) => get(scope, p) ?? '');
    if (!m) return res + fill(t.slice(i));
    res += fill(t.slice(i, m.index)); let depth = 1, j = re.lastIndex; const tag = new RegExp(`<(/?)sc-${m[1]}\\b[^>]*>`, 'g'); let end;
    while (depth) { tag.lastIndex = j; end = tag.exec(t); depth += end[1] ? -1 : 1; j = tag.lastIndex; }
    const body = t.slice(re.lastIndex, end.index), val = get(scope, /(?:value|list)="\{\{([^}]*)\}\}"/.exec(m[2])[1]);
    if (m[1] === 'if') { if (val) res += render(body, scope); } else { const as = /as="(\w+)"/.exec(m[2])[1]; for (const it of val) res += render(body, { ...scope, [as]: it }); }
    i = j;
  }
}
export function screen(name) {
  const t = fs.readFileSync(path.join(here, `project/${name}.dc.html`), 'utf8');
  const v = new (new Function(/data-dc-script[^>]*>([\s\S]*?)<\/script>/.exec(t)[1] + ';return Component')())().renderVals();
  return { css: /<style>([\s\S]*?)<\/style>/.exec(t)[1], body: render(t.slice(t.indexOf('</helmet>') + 9, t.indexOf('</x-dc>')), v) };
}
