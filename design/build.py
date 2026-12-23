"""Generates every iOS and Android artboard from template.html."""
import json, datetime, pathlib
here = pathlib.Path(__file__).parent; out = here / "project"
T = (here / "template.html").read_text()
HIST4 = "[[0,'yes'],[1,'yes'],[2,'yes'],[3,'yes']]"
HIST12 = "WORDS.map((_, i) => [i, i === 2 || i === 10 ? 'no' : 'yes'])"
SCREENS = {"Home":("home","Ana sayfa","{}"),"Baslangic":("start","Başlangıç","{}"),"Kart":("cards","Kart, ön yüz","{}"),
  "KartArka":("cards","Kart, arka yüz","{flipped:true,i:4,combo:4,best:4,xp:60,known:4,hist:"+HIST4+"}"),
  "TurSonu":("done","Tur sonu","{i:12,xp:184,known:10,best:7,hist:"+HIST12+"}"),
  "Istatistik":("stats","İstatistik","{}"),"Lig":("league","Lig","{}"),"Profil":("profile","Profil","{}")}
ALL = list(SCREENS); DARKSET = ["Home","Kart","KartArka","TurSonu","Istatistik","Lig"]; COVER = ["Home","Kart"]; INNER = ["Home","KartArka","Istatistik","Lig","TurSonu"]
APP = "Dil Sınavı Hazırlık"
LIGHT = ("--bg:#E9F0F7;--f1:#FBFDFF;--f2:#D9E8F6;--f3:#E8EDF8;--f4:#C6DDF3;--ink:#0B1524;--ink2:#4E5C6C;--ink3:#A3B0BF;--tint:#1E6EF4;--no:#C2410C;--btn:#1E6EF4;--mid:#94C0F5;--low:#CBDDF0;"
         "--mat:rgba(255,255,255,.62);--card:rgba(255,255,255,.7);--gls:rgba(255,255,255,.5);--sheet:rgba(246,250,254,.88);--solid:#F6FAFE;--soft:rgba(30,110,244,.11);--fill:rgba(80,110,150,.15);--line:rgba(50,75,110,.22);--lens:rgba(90,120,160,.16);--edge:rgba(255,255,255,.95);--sh:rgba(40,75,125,.13)")
DARK = ("--bg:#0A111C;--f1:#0E1826;--f2:#16273D;--f3:#111C2E;--f4:#1C3450;--ink:#F3F7FC;--ink2:#A9B7C8;--ink3:#5F6E80;--tint:#5CB8FF;--no:#FF8A5C;--btn:#1E6EF4;--mid:#2F6DA8;--low:#2A3E55;"
        "--mat:rgba(120,155,200,.13);--card:rgba(130,165,210,.17);--gls:rgba(140,170,210,.17);--sheet:rgba(28,42,62,.9);--solid:#1B293B;--soft:rgba(92,184,255,.16);--fill:rgba(150,180,215,.18);--line:rgba(170,195,225,.2);--lens:rgba(160,190,225,.2);--edge:rgba(255,255,255,.22);--sh:rgba(0,0,0,.35)")
STYLE = dict(
    mat="background:var(--mat);-webkit-backdrop-filter:blur(30px) saturate(135%);backdrop-filter:blur(30px) saturate(135%);box-shadow:inset 0 0 0 .75px var(--edge),0 10px 30px var(--sh)",
    gls="background:var(--gls);-webkit-backdrop-filter:blur(16px) saturate(130%);backdrop-filter:blur(16px) saturate(130%);box-shadow:inset 0 0 0 .75px var(--edge),inset 0 1.5px 1px -.5px var(--edge),inset 0 -6px 12px -8px var(--edge),0 8px 24px var(--sh)",
    cta="height:52px;flex:none;width:100%;padding:0 22px;border:0;border-radius:26px;background:var(--btn);color:#FFFFFF;font-weight:600;font-size:17px;letter-spacing:-.02em;box-shadow:inset 0 1px 0 rgba(255,255,255,.35),0 8px 20px rgba(30,110,244,.24);cursor:pointer",
    btn2="height:52px;padding:0;border:0;border-radius:26px;color:var(--ink);font-weight:600;font-size:17px;letter-spacing:-.02em;cursor:pointer;display:flex;align-items:center;justify-content:center;gap:8px",
    LT="font-weight:700;font-size:34px;line-height:41px;letter-spacing:-.02em", T2="font-weight:700;font-size:22px;line-height:28px;letter-spacing:-.02em",
    HL="font-weight:600;font-size:17px;line-height:22px", SB="font-size:15px;line-height:20px;letter-spacing:-.015em", FN="font-size:13px;line-height:18px;letter-spacing:-.005em")
SF = "-apple-system,'SF Pro Display',system-ui,sans-serif"; RB = "Roboto,system-ui,sans-serif"
def phone(W,H,top,body,nav,rad):
    s = f"display:flex;flex-direction:column;padding:{top}px 20px "
    return dict(W=W,H=H,body=body,nav=nav,radius=rad,scrRail=s+"112px",scrFull=s+"30px",col="display:contents",fill=1,cellR="",cellCard="",
        navGrid="grid-template-columns:repeat(5,minmax(0,1fr))",lens="top:0;left:{{lensX}};width:20%;height:54px",wide="false",hWide="false",barMax=98,barS=96,rows4=4,ring=216,ringF=64)
def unfolded(W,H,body,nav,rad):
    """Two panes split exactly at the hinge (W/2), 12 px clear on each side."""
    half = W//2-12; base = "display:grid;column-gap:24px;"
    return dict(W=W,H=H,body=body,nav=nav,radius=rad,
        scrRail=base+f"grid-template-columns:{half-100}px {half-16}px;padding:24px 16px 24px 100px",
        scrFull=base+f"grid-template-columns:{half-24}px {half-24}px;grid-template-rows:[[rows]];padding:24px",
        col="display:flex;flex-direction:column;gap:18px;min-width:0;justify-content:[[just]]",fill="none",cellR="grid-column:2;",cellCard="grid-column:1;grid-row:1/-1;",
        navGrid="grid-template-rows:repeat(5,54px)",lens="left:0;top:{{lensX}};width:100%;height:54px",wide="true",hWide="true",barMax=H-320,barS=H-405,rows4=6,ring=290,ringF=86)
IOSNAV = "left:20px;right:20px;bottom:22px;padding:4px;border-radius:31px"
ANDNAV = "left:0;right:0;bottom:0;padding:8px 12px 18px;border-radius:26px 26px 0 0"
# iPhone Duo: App Store screenshot sizes (1398x2034 outer, 2007x2853 inner) divided by an assumed @3x.
# Galaxy Z Fold8: panel pixels from Samsung divided by an assumed density of 2.625.
ROWS = [
 ("tel","iOS","iOS",phone(390,844,58,SF,IOSNAV,44),ALL),
 ("tel","iOS, koyu","Koyu",phone(390,844,58,SF,IOSNAV,44),DARKSET),
 ("tel","Android","Android",phone(412,892,44,RB,ANDNAV,32),ALL),
 ("fold","iPhone Duo, kapalı","DuoDis",phone(466,678,40,SF,IOSNAV,44)|dict(ring=164,ringF=48),COVER),
 ("fold","iPhone Duo, açık","DuoIc",unfolded(951,669,SF,"left:16px;top:50%;transform:translateY(-50%);width:70px;padding:5px;border-radius:32px",44),INNER),
 ("fold","Galaxy Z Fold, kapalı","FoldDis",phone(475,751,40,RB,ANDNAV,28)|dict(ring=196,ringF=58),COVER),
 ("fold","Galaxy Z Fold, açık","FoldIc",unfolded(932,704,RB,"left:0;top:0;bottom:0;width:84px;padding:0 7px;border-radius:0 28px 28px 0;display:grid;align-content:center",28),INNER)]
boards, order, notes, ys = {}, [], {}, {"tel":0,"fold":0}
for page, label, stem, dev, screens in ROWS:
    y = ys[page]
    for n, f in enumerate(screens):
        scr, title, init = SCREENS[f]; name = "Main.dc.html" if stem+f=="iOSHome" else f"{stem}{f}.dc.html"
        v = dict(dev, **STYLE, app=APP, vars=DARK if stem=="Koyu" else LIGHT, title=f"{label} · {title}", screen=scr, init=init,
                 rows="auto auto minmax(0,1fr) auto" if scr=="cards" else "minmax(0,1fr)", just="center" if scr in ("start","done") else "space-between" if scr=="home" else "flex-start")
        for h in ("start","home","cards","done","stats","league","profile"): v["h"+h.capitalize()] = "true" if h==scr else "false"
        v["hTabs"] = "true" if scr in ("home","stats","league","profile") else "false"
        t = T
        for _ in range(3):
            for k,x in v.items(): t = t.replace(f"[[{k}]]", str(x))
        (out/name).write_text(t); order.append(name)
        boards[name] = dict(x=n*(dev["W"]+80),y=y,w=dev["W"],h=dev["H"],title=v["title"],is_interactive=True,radius=dev["radius"],page=page)
    notes["t-"+stem] = dict(x=0,y=y-240,text=label,kind="title1",maxW=len(screens)*(dev["W"]+80)-80,page=page)
    ys[page] = y+dev["H"]+420
for name, y0, w, h, title in (("Mockup",0,2760,1270,"Mockup · telefon"),("MockupKatlanir",1390,2760,1130,"Mockup · katlanır")):
    boards[name+".dc.html"] = dict(x=0,y=y0,w=w,h=h,title=title,page="mock"); order.append(name+".dc.html")
(out/"canvas.json").write_text(json.dumps({"v":3,"createdOnFiles":{"v":1,"at":"2026-12-23T18:10:00Z"},"title":"Kelime uygulaması iOS ve Android tasarımı","launch":{"view":"canvas","page":"mock"},"pages":[{"id":"mock","name":"Mockup"},{"id":"tel","name":"Telefon"},{"id":"fold","name":"Katlanır"}],"boards":boards,"order":order,"notes":notes,"designSystems":[]},ensure_ascii=False,indent=1))
print(len(order),"artboards")
