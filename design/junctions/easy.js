// node easy.js [tries]: the easy junctions (List 13, the user: "whoever is in a wrong lane moves when told; if there is no
// way to the right side, work out how"). Writes the "easy" part of FindingNaresh/scripts/world/KnotLevels.gd.
// New against many.js: a car in the wrong lane is [pulled out at column a, meant to be back in at b]; told to back up he goes
// back behind a into his own lane and stays there. What has to hold for each one:
//   at most one stands in the wrong lane, a calm, nervous or phone driver (they do as told), and always one does, or somebody
//   who wants into the one-car road stands against one who wants out;
//   a driver backs only out of the wrong lane, or to make the room the next one needs; nobody backs twice;
//   solvable in 2 to 5 signs, no dead ends in any order, nobody leaves at once, the queues get away, the van can't get past.
const fs=require('fs');
const W0=-3,W1=18,SD=9,CI=8,rng=(a,b)=>{const o=[],s=a<=b?1:-1;for(let i=a;i!=b+s;i+=s)o.push(i);return o};
function track(f,to,sh,nw){const CO=nw?CI:7;
 if(f=='S')return to=='W'?[...rng(SD,1).map(r=>[CO,r]),...rng(CO-1,W0).map(x=>[x,1])]:[...rng(SD,0).map(r=>[CO,r]),...rng(CO+1,W1).map(x=>[x,0])];
 const own=f=='W'?0:1,A=f=='W'?W0:W1,Z=f=='W'?W1:W0;
 if(to=='S')return[...rng(A,CI).map(x=>[x,own]),...rng(own+1,SD).map(r=>[CI,r])];
 return sh?[...rng(A,sh[0]).map(x=>[x,own]),...rng(sh[0],sh[1]).map(x=>[x,1-own]),...rng(sh[1],Z).map(x=>[x,own])]:rng(A,Z).map(x=>[x,own])}
const K=q=>q[0]+','+q[1];
class G{constructor(cars,nw,tails=true){this.nw=nw;this.c=cars.map(c=>{const t=track(c.from,c.to,c.sh,nw).map(K),cl=track(c.from,c.to,null,nw).map(K);
   return{...c,t,cl,back:c.sh?Math.abs(c.sh[0]-(c.from=='W'?W0:W1))-1:-99,min:Math.max(0,c.p-c.room)}});      // never below 0: that means "gone", and three were kept that nobody could solve (Dec 29)
  this.walls=new Set();this.q=[];this.ok=true;
  if(tails)for(const c of this.c){if(c.mind=='pushy'||(c.from=='S'&&nw))continue;const n=c.min-c.len;if(n<1)continue;this.q.push([c.cl.indexOf(c.t[n]),c.cl])}
  for(const[n,cl]of this.q)for(const k of[n,n-1]){if(n<1||this.walls.has(cl[k]))this.ok=false;this.walls.add(cl[k])}
  const seen=new Set(this.walls);for(const c of this.c)for(let k=0;k<c.len;k++){const z=c.t[c.p-k];if(!z||seen.has(z))this.ok=false;seen.add(z)}
  this.s={p:this.c.map(c=>c.p),k:this.c.map(c=>!c.sh),a:this.c.map(c=>c.mind!='phone'),m:false};this.settle(this.s)}
 T(s,i){return s.k[i]?this.c[i].cl:this.c[i].t}
 occ(s,but){const o=new Set(this.walls);s.p.forEach((p,i)=>{if(i!=but&&p>=0)for(let k=0;k<this.c[i].len&&p-k>=0;k++)o.add(this.T(s,i)[p-k])});return o}
 cp(s){return{p:[...s.p],k:[...s.k],a:[...s.a],m:s.m}}
 step(s,i){if(++s.p[i]>=this.T(s,i).length-1)s.p[i]=-1}
 settle(s){for(let on=true;on;){on=false;this.c.forEach((c,i)=>{if(c.mind!='pushy')return;while(s.p[i]>=0&&!this.occ(s,i).has(this.T(s,i)[s.p[i]+1])){this.step(s,i);on=true}})}}
 clear(s,i){const o=this.occ(s,i),t=this.T(s,i);for(let k=s.p[i]+1;k<t.length;k++)if(o.has(t[k]))return false;return true}
 mv(s0,i,w){const c=this.c[i];if(s0.p[i]<0)return null;const s=this.cp(s0);
  if(w==0){if(s.a[i])return null;s.a[i]=true;return s}
  if(!s.a[i]||c.mind=='pushy')return null;
  if(w==2){if(!this.clear(s,i))return null;s.p[i]=-1;this.settle(s);return s}
  if(c.mind=='arrogant'&&!s.m)return null;if(w==1&&c.mind=='nervous'&&!this.clear(s,i))return null;
  let moved=false;while(s.p[i]>=0){const o=this.occ(s,i),t=this.T(s,i);
   if(w==1){if(o.has(t[s.p[i]+1]))break;this.step(s,i)}
   else{if(s.p[i]<=c.min||o.has(t[s.p[i]-c.len]))break;s.p[i]--;s.m=s.m||s.p[i]<c.p;if(!s.k[i]&&s.p[i]<=c.back)s.k[i]=true}
   moved=true;this.settle(s)}
  return moved?s:null}
 van(){const f=new Set(this.walls);this.c.forEach(c=>{for(let k=0;k<c.len;k++)f.add(c.t[c.p-k])});const fr=(r,a,b)=>rng(a,b).every(x=>!f.has(x+','+r));
  const q=[[-12,0]],S=new Set(['-12,0']);while(q.length){const[x,r]=q.pop();if(x>21)return true;const n=[];if(fr(r,x,x+2))n.push([x+1,r]);if(fr(0,x,x+3)&&fr(1,x,x+3))n.push([x+2,1-r]);
   for(const z of n)if(!S.has(z+'')){S.add(z+'');q.push(z)}}return false}
 queues(){let t=this.q.map(([n,cl])=>({c:[cl[n],cl[n-1]],w:cl.slice(n+1)}));for(let on=true;on&&t.length;){on=false;for(const c of t)if(!t.some(o=>o!=c&&o.c.some(z=>c.w.includes(z)))){t=t.filter(o=>o!=c);on=true;break}}return!t.length}
 run(){if(!this.ok||this.van()||!this.queues())return null;for(let i=0;i<this.c.length;i++)if(this.mv(this.s,i,2))return null;
  if(this.c.some((c,i)=>this.s.p[i]!=c.p))return null;
  const key=s=>JSON.stringify(s),ids=new Map([[key(this.s),0]]),todo=[this.s],back=[[]],P=[null];let first=-1;
  for(let h=0;h<todo.length;h++){if(todo.length>4000)return null;const s=todo[h];if(s.p.every(p=>p<0)){if(first<0)first=h;continue}
   for(let i=0;i<this.c.length;i++)for(const w of[1,-1,0,2]){const n=this.mv(s,i,w);if(!n)continue;const kk=key(n);let j=ids.get(kk);
    if(j==null){j=todo.length;ids.set(kk,j);todo.push(n);back.push([]);P.push([h,(i+1)+({1:'+','-1':'-',0:'k',2:'*'})[w]])}back[j].push(h)}}
  if(first<0)return null;const ok=new Set(),q=[];todo.forEach((s,h)=>{if(s.p.every(p=>p<0)){ok.add(h);q.push(h)}});while(q.length)for(const b of back[q.pop()])if(!ok.has(b)){ok.add(b);q.push(b)}
  if(ok.size!=todo.length)return null;const way=[];for(let h=first;P[h];h=P[h][0])way.unshift(P[h][1]);return way}}
module.exports={G,track};
if(require.main===module){
let seed=7;const R=n=>{seed=(seed+0x6D2B79F5)|0;let t=Math.imul(seed^seed>>>15,1|seed);t=t+Math.imul(t^t>>>7,61|t)^t;return Math.floor(((t^t>>>14)>>>0)/4294967296*n)},pick=a=>a[R(a.length)];
const out=[],shapes={};
for(let n=0;n<(+process.argv[2]||400000)&&out.length<4000;n++){const nw=R(2)==1,N=3+(R(3)==0?1:0),cars=[];
 for(let i=0;i<N;i++){const from=pick(['W','E','S']),to=pick(from=='S'?['W','E']:from=='W'?['E','E','S']:['W','W','S']),len=i==0?3:2;let sh=null,mind=pick(['calm','calm','nervous','phone','arrogant','pushy']),p,room;
  if(from!='S'&&to!='S'&&R(2)&&!cars.some(c=>c.sh)){const d=from=='W'?1:-1,a=from=='W'?1+R(8):8+R(8);sh=[a,a+d*(4+R(5))];if(sh[1]<W0+1||sh[1]>W1-1)sh[1]=from=='W'?W1-1:W0+1;
   const ia=Math.abs(a-(from=='W'?W0:W1));p=ia+1+len-1-(R(3)==0?1:0)+R(2);room=p-(ia-1);if(!['calm','nervous','phone'].includes(mind))mind='calm'}
  else{p=from=='S'?3+R(6):from=='W'?6+R(9):5+R(9);room=mind=='pushy'?0:R(5)}
  cars.push({from,to,sh,p,len,mind,room})}
 if(cars.filter(c=>c.mind=='phone').length>1||cars.filter(c=>c.mind=='pushy').length>1||cars.filter(c=>c.mind=='arrogant').length>1)continue;
 const wrong=cars.some(c=>c.sh),against=nw&&cars.some(c=>c.from=='S')&&cars.some(c=>c.to=='S');if(!wrong&&!against)continue;
 const g=new G(cars,nw),way=g.run();if(!way)continue;const signs=way.filter(w=>!w.endsWith('*'));if(signs.length<2||signs.length>5)continue;
 const backs=way.filter(w=>w.endsWith('-'));if(!backs.length||new Set(backs).size!=backs.length||backs.length>2)continue;
 if(wrong&&!backs.some(b=>cars[b[0]-1].sh))continue;                       // the one in the wrong lane is what it is about
 const sh=cars.map(c=>c.from+c.to+(c.sh?'x':'')).sort().join(),full=sh+cars.map(c=>c.from+c.mind[0]+c.mind[1]).sort().join()+nw;if(shapes[full])continue;shapes[full]=1;
 out.push({cars,nw,way,sh,phone:cars.some(c=>c.mind=='phone'),signs:signs.length,w:wrong})}
const kept=[],used={};const take=(f,n)=>{for(let k=0;k<n;k++){const c=out.filter(x=>!kept.includes(x)&&f(x)).sort((a,b)=>(used[a.sh]||0)-(used[b.sh]||0)||a.signs-b.signs)[0];if(!c)break;kept.push(c);used[c.sh]=(used[c.sh]||0)+1}};
take(x=>!x.phone&&x.w&&!x.cars.some(c=>c.mind=='arrogant')&&x.cars.length==3,5);take(x=>!x.phone&&x.w,3);take(x=>x.phone&&x.w,3);take(x=>!x.w&&!x.phone,2);take(x=>!x.w,1);
console.log('found',out.length,'kept',kept.length,kept.map(x=>x.sh+' '+x.way.join(' ')).join('\n'));
const M={calm:'PASSIVE',nervous:'CAREFUL',phone:'CARELESS',arrogant:'ARROGANT',pushy:'AGGRESSIVE'},KF=[['hatch',0],['estate',3],['van',2],['pickup',1],['estate',1],['hatch',2]];
const row=(c,i,n)=>{const f=c.len==3?['truck',4]:KF[(i*2+n)%6];return`			["${c.from}", "${c.to}", ${c.sh?`[${c.sh}]`:'null'}, ${c.p}, ${c.len}, M.${M[c.mind]}, ${c.room}, "${f[0]}", ${f[1]}]`};
const lv=(x,n,t)=>`		{"narrow": ${x.nw}, "way": "${x.way.join(' ')}", "cars": [\n${x.cars.map((c,i)=>row(c,i,n)).join(',\n')}]},\n`;
const f=__dirname+'/../../FindingNaresh/scripts/world/KnotLevels.gd';let s=fs.readFileSync(f,'utf8').replace(/\r/g,'');const a=s.indexOf('	"easy": ['),b=s.indexOf('	"medium": [');
fs.writeFileSync(f,s.slice(0,a)+'	"easy": [\n'+kept.map((x,n)=>lv(x,n)).join('')+'	],\n'+s.slice(b))}
