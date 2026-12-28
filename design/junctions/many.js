// AFTER THIS RUN easy.js: it writes the easy ones anew (List 13). This one overwrites the whole file: keep "first" and "second", made by hand.
// node many.js [seconds]: lots of junctions for the game. Runs search.js many times side by side, keeps what holds under
// the game's own rules (one sign = as far as he gets, a clear way out = he may go by himself, the queues behind get away
// too), drops look-alikes and writes FindingNaresh/scripts/world/KnotLevels.gd
const {spawn}=require('child_process'),fs=require('fs'),{Knot,track}=require('./knot.js');
const secs=+process.argv[2]||40,JOBS=8;
const KINDS={easy:{nc:[3,3,4],want:[4,5,5],keep:20,minds:['pushy,phone,calm','phone,nervous,calm','pushy,calm,calm','arrogant,phone,calm','pushy,nervous,calm','pushy,arrogant,calm']},
 medium:{nc:[4,4,5],want:[8,9,9],keep:10,minds:['pushy,phone,calm,arrogant','pushy,phone,nervous,calm','phone,arrogant,nervous,calm','pushy,arrogant,calm,calm']},
 hard:{nc:[5,6,6],want:[12,12,11],keep:4,minds:['pushy,phone,arrogant,calm,nervous','pushy,phone,arrogant,calm,calm,nervous']}};
const page=fs.readFileSync(__dirname+'/page.html','utf8'),LV=eval('('+/const LV=(\{[\s\S]*?\n\s*\{from[\s\S]*?\]\}\});/.exec(page)[1]+')');
const jobs=[];let seed=100;for(const k in KINDS){const q=KINDS[k];q.minds.forEach(m=>[0,1].forEach(nw=>{const i=seed%3;jobs.push({k,a:[++seed,k=='hard'?secs:secs/2,q.nc[i],m,1,1,0,nw],want:q.want[i],nw})}))}
for(let i=0;i<12;i++)jobs.push({k:'hard',a:[900+i,secs,i%3==2?5:6,'',1,1,0,i%4==3?0:1],want:12,nw:i%4==3?0:1,from:JSON.stringify(i%3==2?LV.hard.cars.slice(0,5):LV.hard.cars)});
for(let i=0;i<8;i++)jobs.push({k:'medium',a:[950+i,secs/2,4+i%2,'',1,1,0,i%2],want:9,nw:i%2,from:JSON.stringify(LV.medium.cars)});
// every order of signs, with and without drivers leaving by themselves: is there always a way out?
function holds(cars,nw){const g=new Knot(cars,nw);if(!g.valid())return null;
 const mv=(s,i,w)=>{let r=g.move(s,i,w);if(typeof r=='string')return null;s=r.s;if(w)for(;;){r=g.move(s,i,w);if(typeof r=='string')break;s=r.s}return s};
 const auto=(s,i)=>{if(s.p[i]<0||!s.awake[i]||g.cars[i].mind=='pushy')return null;const T=g.taken(s,i);for(let q=s.p[i]+1;q<=g.cars[i].end;q++)if(T.has(g.cars[i].ids[q]))return null;const n=g.copy(s);n.p[i]=-1;g.settle(n);return n};
 const s0=g.copy(g.start),ids=new Map([[g.key(s0),0]]),todo=[s0],back=[[]],D=[0],P=[null];
 for(let i=0;i<cars.length;i++)if(auto(s0,i))return null;                        // somebody would leave at once
 let first=-1;for(let h=0;h<todo.length;h++){if(todo.length>60000)return null;const s=todo[h];if(g.done(s)){if(first<0)first=h;continue}
  for(let i=0;i<cars.length;i++)for(const w of[1,-1,0,2]){const n=w==2?auto(s,i):mv(s,i,w);if(!n)continue;const kk=g.key(n);let j=ids.get(kk);if(j==null){j=todo.length;ids.set(kk,j);todo.push(n);back.push([]);D.push(D[h]+(w==2?0:1));P.push([h,(i+1)+({1:'+','-1':'-',0:'k',2:'*'})[w]])}back[j].push(h)}}
 if(first<0)return null;const ok=new Uint8Array(todo.length),q=[];todo.forEach((s,h)=>{if(g.done(s)){ok[h]=1;q.push(h)}});while(q.length)for(const b of back[q.pop()])if(!ok[b]){ok[b]=1;q.push(b)}
 if(ok.some(o=>!o))return null;
 const way=[];for(let h=first;P[h];h=P[h][0])way.unshift(P[h][1]);
 // the queues behind: one after another each finds his whole way clear (as KnotPuzzle._make sets them)
 let t=[];g.cars.forEach((c,i)=>{if(c.mind=='pushy'||(c.from=='S'&&nw))return;const nose=c.min-c.len;if(nose<1)return;const cl=track(c.from,c.to,null,nw),k=cl.findIndex(q=>q+''==c.t[nose]+''),tr=k>=0?cl:c.t,at=k>=0?k:nose;t.push({cells:[tr[at]+'',tr[at-1]+''],way:tr.slice(at+1).map(String)})});
 for(let on=true;on&&t.length;){on=false;for(const c of t){if(!t.some(o=>o!=c&&o.cells.some(z=>c.way.includes(z)))){t=t.filter(o=>o!=c);on=true;break}}}
 if(t.length)return null;
 return{states:todo.length,way,signs:way.filter(w=>!w.endsWith('*')).length}}
const shape=c=>c.map(q=>q.from+q.to+(q.shift!=null?'x':'')+q.mind[0]+q.mind[1]).sort().join(),where=c=>c.map(q=>q.from+q.to+(q.shift!=null?'x':'')).sort().join();
const found={easy:[],medium:[],hard:[]};let live=0,raw=0;
function next(){while(live<JOBS&&jobs.length){const j=jobs.shift();live++;let o='';const p=spawn('node',['search.js',...j.a],{cwd:__dirname,env:{...process.env,WANT:j.want,TOP:8,...(j.from?{FROM:j.from}:{})}});p.stdout.on('data',d=>o+=d);p.on('close',()=>{live--;for(const l of o.split('\n')){const m=/dead \d+ (\[.*\])/.exec(l);if(!m)continue;raw++;const cars=JSON.parse(m[1]),r=holds(cars,!!j.nw);if(r)found[j.k].push({cars,nw:!!j.nw,...r})}next()})}if(!live&&!jobs.length)write()}
function write(){const M={calm:'PASSIVE',nervous:'CAREFUL',phone:'CARELESS',arrogant:'ARROGANT',pushy:'AGGRESSIVE'},KD=['hatch','estate','van','pickup'];let g=`class_name KnotLevels
extends RefCounted

## The junctions of KnotPuzzle. MADE BY design/junctions/many.js, which proves for each one that it can be solved and that no
## mistake locks anybody out. The first of each kind is the one of the page (junctions.html).
## A car: from, to, overtook until column (or null), front at, length, mind, spaces he can back, kind, paint.

const M := TrafficCar.Mind
const ALL := {
`;
 const NAMES={easy:'easy',medium:'medium',hard:'hardest'},KF=[['truck',4],['hatch',0],['estate',3],['van',2],['pickup',1],['estate',1],['hatch',2]];
 for(const k in KINDS){const base=LV[k],b=holds(base.cars,base.narrow);if(!b)throw k+' of the page fails';const all=[{cars:base.cars,nw:base.narrow,...b}],seen=new Set([shape(base.cars)]),w={};
  // most different first: how often its set of ways was taken already
  const pool=found[k].filter(x=>k=='easy'?x.signs>=2&&x.signs<=6:k=='medium'?x.signs>=5&&x.signs<=10:x.signs>=6);
  while(all.length<KINDS[k].keep){const c=pool.filter(x=>!seen.has(shape(x.cars))).sort((a,b)=>(w[where(a.cars)]||0)-(w[where(b.cars)]||0)||b.signs-a.signs)[0];if(!c)break;seen.add(shape(c.cars));w[where(c.cars)]=(w[where(c.cars)]||0)+1;all.push(c)}
  g+=`	"${NAMES[k]}": [\n`;all.forEach((x,n)=>{let used=0;g+=`		{"narrow": ${x.nw}, "way": "${x.way.join(' ')}", "cars": [\n`+x.cars.map((c,i)=>{const kf=c.len==3?KF[0]:n==0?[['hatch',0],['estate',3],['van',2],['pickup',1],['estate',1]][used++%5]:KF[1+(used++*2+n)%6];return `			["${c.from}", "${c.to}", ${c.shift??'null'}, ${c.p}, ${c.len}, M.${M[c.mind]}, ${c.room}, "${kf[0]}", ${kf[1]}]`}).join(',\n')+']},\n'});g+='	],\n';
  console.log(k,'found',found[k].length,'kept',all.length,all.map(x=>x.signs+(x.nw?'n':'')).join(' '))}
 fs.writeFileSync(__dirname+'/../../FindingNaresh/scripts/world/KnotLevels.gd',g+'}\n');console.log('looked at',raw)}
next();
