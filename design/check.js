// Runs each artboard's logic without a browser: holes resolve, a full 12-word round completes.
const fs=require('fs'),path=require('path'),assert=require('assert');const dir=path.join(__dirname,'project');
global.DCLogic=class{constructor(){this.props={}}setState(u){const n=typeof u==='function'?u(this.state):u;this.state={...this.state,...n}}};
global.matchMedia=()=>({matches:true});global.setTimeout=f=>{f();return 0};
for(const f of fs.readdirSync(dir).filter(f=>f.endsWith('.dc.html')&&!f.startsWith('Mockup'))){
 const t=fs.readFileSync(path.join(dir,f),'utf8');const js=t.match(/data-dc-script[^>]*>([\s\S]*?)<\/script>/)[1];
 const C=new Function(js+';return Component')();const c=new C();const v=c.renderVals();
 const loops=new Set([...t.matchAll(/as="(\w+)"/g)].map(m=>m[1]));
 for(const [,h] of t.split('<script type="text/x-dc"')[0].matchAll(/\{\{\s*([\w.]+)\s*\}\}/g)){const [a,b]=h.split('.');if(['true','false'].includes(a)||loops.has(a))continue;assert(a in v,f+' missing '+h);if(b)assert(b in v[a],f+' missing '+h)}
 for(const m of t.matchAll(/<sc-for list="\{\{(\w+)(?:\.(\w+))?\}\}" as="(\w+)"/g)){const l=m[2]?v[m[1]][m[2]]:v[m[1]];assert(Array.isArray(l),f+m[1]);if(l.length)for(const [,k] of t.matchAll(new RegExp('\\{\\{'+m[3]+'\\.(\\w+)\\}\\}','g')))assert(k in l[0],f+' '+m[3]+'.'+k)}
 for(const tag of['div','span','button','sc-if','sc-for','svg','nav','h1','h2','p'])assert.equal((t.match(new RegExp('<'+tag+'[\\s>]','g'))||[]).length,(t.match(new RegExp('</'+tag+'>','g'))||[]).length,f+' '+tag);
 c.setState({screen:'cards',i:0,known:0,xp:0,combo:0,best:0,flipped:false});
 for(let i=0;i<12;i++){c.swipe('yes');if(c.state.check)c.answer(c.state.check.i)}
 assert.equal(c.state.screen,'done');assert.equal(c.state.known,12);assert.equal(c.renderVals().done,30);
 c.go('cards');assert.equal(c.state.i,0);c.swipe('no');assert.equal(c.state.combo,0);assert.equal(c.state.weak,15);
}
console.log('ok');
