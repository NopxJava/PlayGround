#!/usr/bin/env bash
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
cd "$PROJECT_DIR"
: "${OPENCODE_WEB_DIR:?OPENCODE_WEB_DIR must point to worker metadata storage}"
PORT="${PORT:-3000}"
export PORT

run() { /usr/bin/time -p "$@"; }
BUILT_DIR="$PROJECT_DIR/dist"
run mkdir -p "$BUILT_DIR" "$OPENCODE_WEB_DIR"

# Install and build an existing package project when it declares a build.
if [[ -f package.json ]]; then
  if [[ -f package-lock.json ]]; then
    run npm ci --no-audit --no-fund
  else
    run npm install --no-audit --no-fund
  fi
  if run node -e 'const p=require("./package.json");process.exit(p.scripts?.build?0:1)'; then
    run npm run build
  fi
fi

# Normalize a plain static project into dist without ever writing build output
# to worker metadata or the runner's temporary directory.
if [[ ! -f "$BUILT_DIR/index.html" && -f "$PROJECT_DIR/index.html" ]]; then
  run cp "$PROJECT_DIR/index.html" "$BUILT_DIR/index.html"
fi

# This repository may be a fresh scaffold with no app source yet. Generate a
# self-contained playable fallback in the project build directory so preview
# startup and capture remain useful instead of serving an empty page.
if [[ ! -f "$PROJECT_DIR/index.html" && ! -f "$PROJECT_DIR/package.json" ]]; then
  run tee "$BUILT_DIR/index.html" >/dev/null <<'HTML'
<!doctype html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1,maximum-scale=1,user-scalable=no"><meta name="theme-color" content="#10101d"><title>Brainrot Heist — 3D Arena</title>
<style>
:root{color-scheme:dark;font-family:Inter,ui-sans-serif,system-ui,-apple-system,Segoe UI,sans-serif}*{box-sizing:border-box}html,body{margin:0;width:100%;height:100%;overflow:hidden;background:#10101d;color:#fff}#game-root{position:relative;width:100%;height:100%;min-height:420px;background:radial-gradient(ellipse at 50% 40%,#28224a 0,#111222 62%,#080910 100%)}canvas{display:block;width:100%;height:100%;touch-action:none}.brand{position:absolute;top:clamp(14px,3vw,30px);left:clamp(16px,4vw,48px);pointer-events:none;text-shadow:0 3px 20px #000}.eyebrow{font-size:10px;letter-spacing:.28em;color:#a6f5c5;font-weight:900}.brand h1{font-size:clamp(22px,4vw,40px);line-height:.95;margin:7px 0 0;font-weight:1000;letter-spacing:-.06em}.brand h1 span{color:#f9d761}.hud{position:absolute;top:clamp(14px,3vw,30px);right:clamp(14px,4vw,48px);display:flex;gap:10px}.card{background:#171829d9;border:1px solid #ffffff20;border-radius:14px;padding:10px 15px;box-shadow:0 8px 30px #0005;backdrop-filter:blur(8px);min-width:88px}.label{display:block;color:#a8aabd;font-size:9px;font-weight:900;letter-spacing:.14em}.value{font-size:20px;font-weight:950;color:#fff}.value.gold{color:#f9d761}.tip{position:absolute;left:50%;bottom:22px;transform:translateX(-50%);white-space:nowrap;padding:10px 16px;border:1px solid #ffffff24;background:#141525dc;border-radius:999px;color:#dfe0ee;font-size:12px;box-shadow:0 8px 32px #0005}.tip b{color:#a6f5c5}.toast{position:absolute;top:27%;left:50%;transform:translate(-50%,-50%);font-size:clamp(20px,4vw,32px);font-weight:1000;text-align:center;text-shadow:0 4px 20px #000;pointer-events:none;opacity:0;transition:opacity .2s}.toast.show{opacity:1}.controls{position:absolute;right:18px;bottom:18px;display:none;grid-template-columns:repeat(3,44px);gap:4px}.controls button{height:42px;border:1px solid #ffffff30;border-radius:10px;background:#1a1b30d9;color:white;font-size:18px;font-weight:900;touch-action:none}.controls button:nth-child(1){grid-column:2}.controls button:nth-child(2){grid-column:1;grid-row:2}.controls button:nth-child(3){grid-column:2;grid-row:2}.controls button:nth-child(4){grid-column:3;grid-row:2}@media(max-width:650px){.hud{top:auto;right:12px;bottom:78px;gap:6px}.card{min-width:67px;padding:7px 9px}.value{font-size:16px}.label{font-size:8px}.brand{top:14px;left:15px}.brand h1{font-size:23px}.tip{left:12px;right:12px;bottom:13px;transform:none;text-align:center;font-size:10px;padding:9px 7px}.controls{display:grid}.toast{top:40%}}
</style></head>
<body><main id="game-root"><canvas id="scene" aria-label="Brainrot Heist 3D arena game"></canvas><header class="brand"><div class="eyebrow">NEON CITY • SEASON 01</div><h1>BRAINROT <span>HEIST</span></h1></header><aside class="hud"><div class="card"><span class="label">CASH</span><span class="value gold" id="cash">$0</span></div><div class="card"><span class="label">BRAINROTS</span><span class="value" id="count">0 / 5</span></div><div class="card"><span class="label">HEIST TIME</span><span class="value" id="clock">90</span></div></aside><div class="toast" id="toast"></div><div class="tip"><b>WASD / ARROWS</b> move · steal glowing brainrots · return to your <b>BASE</b> to bank them</div><div class="controls" aria-label="Touch movement"><button data-dir="up">▲</button><button data-dir="left">◀</button><button data-dir="down">▼</button><button data-dir="right">▶</button></div></main>
<script>
(()=>{const canvas=document.querySelector('#scene'),ctx=canvas.getContext('2d'),cashEl=document.querySelector('#cash'),countEl=document.querySelector('#count'),clockEl=document.querySelector('#clock'),toastEl=document.querySelector('#toast');let w=0,h=0,dpr=1,last=0,elapsed=0,toastTimer=0,cash=0,time=90;const keys=new Set(),player={x:0,z:0},loot=[{x:-5,z:-3,n:'TUNG TUNG',c:'#ff725e',v:90},{x:4,z:-5,n:'BOMBARDINO',c:'#a888ff',v:160},{x:6,z:2,n:'TRALALERO',c:'#58dcff',v:120},{x:-3,z:5,n:'CAPPUCCINO',c:'#ffb95e',v:80},{x:0,z:-8,n:'BOOM BOOM',c:'#f45bb4',v:200}],bots=[{x:7,z:-3,t:0},{x:-7,z:1,t:2},{x:2,z:7,t:4}],bag=[],bank={x:-7,z:-6};
function resize(){dpr=Math.min(devicePixelRatio||1,2);w=canvas.clientWidth;h=canvas.clientHeight;canvas.width=Math.floor(w*dpr);canvas.height=Math.floor(h*dpr);ctx.setTransform(dpr,0,0,dpr,0,0)}new ResizeObserver(resize).observe(canvas);resize();
function project(x,z,y=0){const s=Math.min(w/27,h/19);return{x:w*.5+(x-z)*s*.68,y:h*.51+(x+z)*s*.36-y*s*.8, s}}
function poly(points,fill,stroke){ctx.beginPath();points.forEach((p,i)=>{const q=project(p[0],p[1],p[2]||0);i?ctx.lineTo(q.x,q.y):ctx.moveTo(q.x,q.y)});ctx.closePath();ctx.fillStyle=fill;ctx.fill();if(stroke){ctx.strokeStyle=stroke;ctx.lineWidth=1.5;ctx.stroke()}}
function block(x,z,ww,dd,hh,color,glow=''){const top=[[x,z,hh],[x+ww,z,hh],[x+ww,z+dd,hh],[x,z+dd,hh]],p=top.map(v=>project(...v)),front=[project(x,z+dd,0),project(x+ww,z+dd,0),project(x+ww,z+dd,hh),project(x,z+dd,hh)],side=[project(x+ww,z,0),project(x+ww,z+dd,0),project(x+ww,z+dd,hh),project(x+ww,z,hh)];if(glow){ctx.shadowColor=glow;ctx.shadowBlur=22}ctx.beginPath();front.forEach((q,i)=>i?ctx.lineTo(q.x,q.y):ctx.moveTo(q.x,q.y));ctx.closePath();ctx.fillStyle=shade(color,.62);ctx.fill();ctx.beginPath();side.forEach((q,i)=>i?ctx.lineTo(q.x,q.y):ctx.moveTo(q.x,q.y));ctx.closePath();ctx.fillStyle=shade(color,.78);ctx.fill();ctx.beginPath();p.forEach((q,i)=>i?ctx.lineTo(q.x,q.y):ctx.moveTo(q.x,q.y));ctx.closePath();ctx.fillStyle=color;ctx.fill();ctx.shadowBlur=0;ctx.strokeStyle='#ffffff25';ctx.stroke()}
function shade(hex,k){const n=parseInt(hex.slice(1),16),r=Math.max(0,Math.floor((n>>16)*k)),g=Math.max(0,Math.floor(((n>>8)&255)*k)),b=Math.max(0,Math.floor((n&255)*k));return`rgb(${r},${g},${b})`}
function text(s,x,z,y,color='#fff',size=10){const p=project(x,z,y);ctx.font=`900 ${size}px ui-sans-serif,system-ui`;ctx.textAlign='center';ctx.lineWidth=3;ctx.strokeStyle='#10101d';ctx.strokeText(s,p.x,p.y);ctx.fillStyle=color;ctx.fillText(s,p.x,p.y)}
function character(x,z,color,label,isPlayer=false){const p=project(x,z),s=p.s;ctx.save();ctx.translate(p.x,p.y);ctx.fillStyle='#0007';ctx.beginPath();ctx.ellipse(0,2,s*.32,s*.16,0,0,7);ctx.fill();ctx.shadowColor=color;ctx.shadowBlur=isPlayer?20:10;ctx.fillStyle=color;ctx.beginPath();ctx.roundRect(-s*.2,-s*.77,s*.4,s*.67,s*.12);ctx.fill();ctx.shadowBlur=0;ctx.fillStyle='#ffe2c8';ctx.beginPath();ctx.arc(0,-s*.86,s*.19,0,7);ctx.fill();ctx.fillStyle='#202030';ctx.fillRect(-s*.13,-s*.9,s*.07,s*.04);ctx.fillRect(s*.06,-s*.9,s*.07,s*.04);ctx.restore();text(label,x,z,-s*.98,isPlayer?'#b4ffd0':'#ffb2b2',9)}
function orb(item){const p=project(item.x,item.z),bob=Math.sin(elapsed*3+item.x)*5;ctx.save();ctx.shadowColor=item.c;ctx.shadowBlur=24;ctx.fillStyle=item.c;ctx.beginPath();ctx.arc(p.x,p.y-22-bob,12,0,7);ctx.fill();ctx.shadowBlur=0;ctx.fillStyle='#fff9';ctx.beginPath();ctx.arc(p.x-4,p.y-26-bob,4,0,7);ctx.fill();ctx.restore();text(item.n,item.x,item.z,-37-bob,item.c,8)}
function draw(){ctx.clearRect(0,0,w,h);const s=Math.min(w/27,h/19);const floor=[[ -10,-10,0],[10,-10,0],[10,10,0],[-10,10,0]];poly(floor,'#20203a','#66618c');for(let i=-10;i<=10;i++){let a=project(i,-10),b=project(i,10),c=project(-10,i),d=project(10,i);ctx.strokeStyle='#a49ee41a';ctx.lineWidth=1;ctx.beginPath();ctx.moveTo(a.x,a.y);ctx.lineTo(b.x,b.y);ctx.moveTo(c.x,c.y);ctx.lineTo(d.x,d.y);ctx.stroke()}block(-9,-8,3,3,.65,'#53d99b','#45ffc0');text('YOUR BASE',-7.5,-8.2,-s*.65,'#a5ffd1',10);block(-9,2,2,4,1.8,'#3b3e65');block(5,-9,4,2,2.1,'#34385f');block(6,5,3,2,1.4,'#39345f');block(-3,-1,2,2,.8,'#3a3b62');block(1,2,2,3,1.2,'#303454');for(const item of loot)orb(item);for(const b of bots)character(b.x,b.z,'#e75066','RIVAL');character(player.x,player.z,'#53e4ad','YOU',true);requestAnimationFrame(draw)}requestAnimationFrame(draw);
function notify(msg){toastEl.textContent=msg;toastEl.classList.add('show');clearTimeout(toastTimer);toastTimer=setTimeout(()=>toastEl.classList.remove('show'),1350)}function updateUI(){cashEl.textContent='$'+cash;countEl.textContent=bag.length+' / 5';clockEl.textContent=Math.max(0,Math.ceil(time))}
function step(now){const dt=Math.min(.04,(now-last)/1000||0);last=now;elapsed+=dt;if(time>0)time=Math.max(0,time-dt);const speed=5.1*dt;let dx=0,dz=0;if(keys.has('ArrowUp')||keys.has('w')){dx-=speed;dz-=speed}if(keys.has('ArrowDown')||keys.has('s')){dx+=speed;dz+=speed}if(keys.has('ArrowLeft')||keys.has('a')){dx-=speed;dz+=speed}if(keys.has('ArrowRight')||keys.has('d')){dx+=speed;dz-=speed}player.x=Math.max(-9,Math.min(9,player.x+dx));player.z=Math.max(-9,Math.min(9,player.z+dz));for(let i=loot.length-1;i>=0;i--){const o=loot[i];if(Math.hypot(player.x-o.x,player.z-o.z)<1.1){bag.push(o);loot.splice(i,1);notify('STOLE '+o.n+'!');}}for(const b of bots){b.t+=dt;if(b.t>5){b.t=0;b.x+=(Math.random()-.5)*3;b.z+=(Math.random()-.5)*3;b.x=Math.max(-8,Math.min(8,b.x));b.z=Math.max(-8,Math.min(8,b.z))}if(bag.length&&Math.hypot(player.x-b.x,player.z-b.z)<.7){bag=[];notify('RIVAL STOLE YOUR BAG!');}}if(bag.length&&Math.hypot(player.x-bank.x,player.z-bank.z)<2.1){cash+=bag.reduce((a,o)=>a+o.v,0);notify('BANKED +$'+bag.reduce((a,o)=>a+o.v,0));bag=[];}if(time===0){notify(cash?'HEIST COMPLETE — CASH $'+cash:'TIME UP — TRY AGAIN');time=-1;}updateUI();requestAnimationFrame(step)}requestAnimationFrame(step);
window.addEventListener('keydown',e=>{const k=e.key.toLowerCase();if(['arrowup','arrowdown','arrowleft','arrowright',' '].includes(k))e.preventDefault();keys.add(k)});window.addEventListener('keyup',e=>keys.delete(e.key.toLowerCase()));document.querySelectorAll('[data-dir]').forEach(btn=>{const map={up:'w',down:'s',left:'a',right:'d'},down=e=>{e.preventDefault();keys.add(map[btn.dataset.dir])},up=e=>{e.preventDefault();keys.delete(map[btn.dataset.dir])};btn.addEventListener('pointerdown',down);['pointerup','pointercancel','pointerleave'].forEach(ev=>btn.addEventListener(ev,up))});
})();
</script></body></html>
HTML
fi

# Declare the exact static directory for deployment before serving it.
run node -e 'const fs=require("node:fs");const path=require("node:path");const project=process.cwd();const metadata=process.env.OPENCODE_WEB_DIR;fs.mkdirSync(metadata,{recursive:true});fs.writeFileSync(path.join(metadata,"deployment-output.json"),JSON.stringify({project,directory:path.join(project,"dist")}))'
export BUILT_DIR
run node --input-type=module -e '
import { createServer } from "node:http";
import { readFileSync, statSync } from "node:fs";
import { resolve, join, extname } from "node:path";
const root=resolve(process.env.BUILT_DIR); const types={".html":"text/html; charset=utf-8",".js":"text/javascript; charset=utf-8",".css":"text/css; charset=utf-8",".json":"application/json",".svg":"image/svg+xml",".png":"image/png",".jpg":"image/jpeg"};
const server=createServer((req,res)=>{try{const pathname=decodeURIComponent(new URL(req.url,"http://localhost").pathname);const file=resolve(root,"."+pathname);if(file!==root&&!file.startsWith(root+"/")){res.writeHead(403);res.end("Forbidden");return}const target=statSync(file).isDirectory()?join(file,"index.html"):file;res.setHeader("Content-Type",types[extname(target)]||"application/octet-stream");res.setHeader("Cache-Control","no-store");res.end(readFileSync(target))}catch{res.writeHead(404);res.end("Not found")}});
server.listen(Number(process.env.PORT||3000),"0.0.0.0",()=>console.log(`Serving ${root} on port ${process.env.PORT||3000}`));
'