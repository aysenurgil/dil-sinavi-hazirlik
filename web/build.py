"""Turns app/assets/legal/*.md into the public web pages in site/.

python3 web/build.py            build drafts
python3 web/build.py --release  fail while any placeholder or draft note is left
"""
import html, pathlib, re, sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / "site"
APP = "Dil Sınavı Hazırlık"
# aydinlatma.md joins when accounts open (PLAN.md, server phase).
PAGES = {"gizlilik": "gizlilik", "kosullar": "kosullar", "kaynaklar": "kaynaklar", "destek": "destek"}
CSS = """:root{color-scheme:light dark;--bg:#e9f0f7;--card:#ffffffb3;--ink:#0b1524;--soft:#4e5c6c;--tint:#1a62dc;--line:#324b6e38}
@media(prefers-color-scheme:dark){:root{--bg:#0a111c;--card:#82a5d22b;--ink:#f3f7fc;--soft:#a9b7c8;--tint:#5cb8ff;--line:#aac3e133}}
*{box-sizing:border-box}body{margin:0;background:var(--bg);color:var(--ink);font:17px/1.55 -apple-system,BlinkMacSystemFont,Roboto,"Segoe UI",sans-serif}
main,nav,footer{max-width:720px;margin:auto;padding:20px}nav{display:flex;flex-wrap:wrap;gap:4px 18px}a{color:var(--tint);padding:8px 0;display:inline-block}
h1{font-size:34px;line-height:1.2;letter-spacing:-.02em;margin:18px 0}h2{font-size:20px;margin:28px 0 6px}p,ul{margin:0 0 12px}ul{padding-left:20px}
article{background:var(--card);border:1px solid var(--line);border-radius:26px;padding:8px 24px 20px}footer{color:var(--soft);font-size:14px}"""


def convert(md):
    out, in_list = [], False
    for line in md.splitlines():
        text = html.escape(line.strip(), quote=False)
        if in_list and not text.startswith("- "):
            out.append("</ul>"); in_list = False
        if not text or text.startswith("# "): continue
        if text.startswith("## "): out.append(f"<h2>{text[3:]}</h2>")
        elif text.startswith("- "):
            if not in_list: out.append("<ul>"); in_list = True
            out.append(f"<li>{text[2:]}</li>")
        else: out.append(f"<p>{text}</p>")
    return "\n".join(out + (["</ul>"] if in_list else []))


def page(title, body, links):
    return (f'<!doctype html><html lang="tr"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">'
            f'<meta http-equiv="Content-Security-Policy" content="default-src \'none\'; style-src \'unsafe-inline\'"><title>{title} | {APP}</title><style>{CSS}</style></head>'
            f'<body><nav aria-label="Sayfalar">{links}</nav><main><h1>{title}</h1><article>{body}</article></main>'
            f'<footer>{APP} bağımsız bir uygulamadır. Sınav adları sahiplerine aittir.</footer></body></html>\n')


sources = {name: (ROOT / "app/assets/legal" / f"{name}.md").read_text(encoding="utf-8") for name in PAGES}
todo = [f"{n}: {m}" for n, t in sources.items() for m in re.findall(r"\[yayından önce eklenecek:[^\]]*\]|^Taslak\..*$", t, re.M)]
if "--release" in sys.argv and todo:
    sys.exit("not ready to publish:\n  " + "\n  ".join(todo))

titles = {n: re.match(r"# (.+)", t)[1] for n, t in sources.items()}
links = "".join(f'<a href="{PAGES[n]}.html">{t}</a>' for n, t in titles.items())
OUT.mkdir(exist_ok=True)
for name, text in sources.items():
    (OUT / f"{PAGES[name]}.html").write_text(page(titles[name], convert(text), links), encoding="utf-8")
(OUT / "index.html").write_text(page(APP, "<p>YDS, YÖKDİL, e-TEP, TOEFL iBT, PTE Academic ve IELTS için akademik İngilizce kelime uygulaması.</p><p>Verileri silme adımları Destek sayfasında.</p>", links), encoding="utf-8")
print(f"{len(sources) + 1} pages, {len(todo)} things to fill in before release")
