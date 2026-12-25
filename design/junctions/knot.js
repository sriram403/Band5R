// The knot at a junction, as a puzzle that can be checked: cars on tracks, moved one space at a time by signs.
// Left-hand traffic. Row 0: eastbound lane, row 1: westbound. Side road goes down: column 7 comes out, column 8 goes in;
// narrow: it is one car wide, in and out share column 8.
const W0=-3,W1=18,SD=9,CI=8;
const rng=(a,b)=>{const o=[];const s=a<=b?1:-1;for(let i=a;i!=b+s;i+=s)o.push(i);return o};
function track(from,to,shift,narrow){const CO=narrow?CI:7;            // shift: he overtook the queue and gets back into his lane at this column
  if(from=='W'){
    if(to=='E')return shift==null?rng(W0,W1).map(x=>[x,0]):[...rng(W0,shift).map(x=>[x,1]),...rng(shift,W1).map(x=>[x,0])];
    const y=shift==null?0:1;return [...rng(W0,CI).map(x=>[x,y]),...rng(y+1,SD).map(r=>[CI,r])]}
  if(from=='E'){
    if(to=='W')return shift==null?rng(W1,W0).map(x=>[x,1]):[...rng(W1,shift).map(x=>[x,0]),...rng(shift,W0).map(x=>[x,1])];
    const y=shift==null?1:0;return [...rng(W1,CI).map(x=>[x,y]),...rng(y+1,SD).map(r=>[CI,r])]}
  return to=='W'?[...rng(SD,1).map(r=>[CO,r]),...rng(CO-1,W0).map(x=>[x,1])]:[...rng(SD,0).map(r=>[CO,r]),...rng(CO+1,W1).map(x=>[x,0])]}
const MINDS=['calm','nervous','phone','arrogant','pushy'];
const id=(x,y)=>(x+8)*16+y;
class Knot{
  constructor(cars,narrow=false){this.narrow=narrow;                      // {name,from,to,shift,p (front, index on the track),len,mind,room}
    this.cars=cars.map(c=>{const t=track(c.from,c.to,c.shift,narrow);return{...c,t,ids:t.map(([x,y])=>id(x,y)),end:t.length-1,min:c.p-c.room}});
    this.walls=new Set();                 // the next car in the queue behind each one
    for(const c of this.cars){c.queue=[];for(let k=1;k<=2;k++){const i=c.min-c.len+1-k;if(i>=0){this.walls.add(c.ids[i]);c.queue.push(i)}}}
    this.start={p:this.cars.map(c=>c.p),awake:this.cars.map(c=>c.mind!='phone'),made:false};
    this.settle(this.start)}
  cells(i,p){const c=this.cars[i],o=[];if(p<0)return o;for(let k=0;k<c.len;k++)if(p-k>=0)o.push(c.ids[p-k]);return o}
  taken(s,but){                           // good until the next call
    const o=this.occ??=new Uint32Array(1024),n=this.tick=(this.tick||0)+1;for(const w of this.walls)o[w]=n;
    for(let i=0;i<s.p.length;i++){const p=s.p[i];if(i==but||p<0)continue;const c=this.cars[i];for(let k=0;k<c.len&&p-k>=0;k++)o[c.ids[p-k]]=n}
    return{has:c=>o[c]==n}}
  valid(){const seen=new Set(this.walls);let n=this.walls.size;if(n!=this.cars.reduce((a,c)=>a+c.queue.length,0))return false;
    for(let i=0;i<this.cars.length;i++)for(const c of this.cells(i,this.cars[i].p)){if(seen.has(c))return false;seen.add(c)}return true}
  fwd(s,i,t){s.p[i]++;if(s.p[i]>=this.cars[i].end)s.p[i]=-1}
  settle(s){                              // the pushy ones take every space before them
    const log=[];for(let on=true;on;){on=false;this.cars.forEach((c,i)=>{if(c.mind!='pushy'||s.p[i]<0)return;const t=this.taken(s,i);
      while(s.p[i]>=0&&!t.has(c.ids[s.p[i]+1])){this.fwd(s,i);on=true;if(!log.includes(i))log.push(i)}})}return log}
  // what: 1 come, -1 back, 0 knock. Returns {s, own} or a reason why not
  move(s,i,what){const c=this.cars[i];if(s.p[i]<0)return 'He is gone.';
    if(what==0){if(s.awake[i])return 'He is already looking at you.';const n=this.copy(s);n.awake[i]=true;return{s:n,own:[]}}
    if(!s.awake[i])return 'He is on his phone. Knock on his window first.';
    if(c.mind=='pushy')return what==1?'He is already as far forward as he can get.':'He never backs up.';
    if(c.mind=='arrogant'&&!s.made)return 'Not before somebody else has backed up.';
    const t=this.taken(s,i);
    if(what==1){if(t.has(c.ids[s.p[i]+1]))return 'Something is in front of him.';
      if(c.mind=='nervous')for(let k=s.p[i]+1;k<=c.end;k++)if(t.has(c.ids[k]))return 'He only goes when his whole way is clear.'}
    else{if(s.p[i]<=c.min)return 'A car is right behind him.';if(t.has(c.ids[s.p[i]-c.len]))return 'Something is behind him.'}
    const n=this.copy(s);if(what==1)this.fwd(n,i);else{n.p[i]--;if(n.p[i]<c.p)n.made=true}
    return{s:n,own:this.settle(n)}}
  copy(s){return{p:[...s.p],awake:[...s.awake],made:s.made}}
  key(s){return s.p.map(p=>String.fromCharCode(p+40)).join('')+s.awake.map(a=>a?1:0).join('')+(s.made?1:0)}
  done(s){return s.p.every(p=>p<0)}
  // fewest signs; one sign carries a car as many spaces as you like. from: any state
  solve(from=this.start,cap=250000){
    const N=this.cars.length,dist=new Map(),prev=new Map();let cur=[[from,-1,0]],nxt=[],d=0;
    const kk=(s,l,w)=>this.key(s)+'|'+l+w;dist.set(kk(from,-1,0),0);let first=[null];
    while(cur.length){
      while(cur.length){const[s,l,w]=cur.pop(),k=kk(s,l,w);if(dist.get(k)<d)continue;
        if(this.done(s)){const path=[];let q=k;while(prev.get(q)){const e=prev.get(q);path.push(e.m);q=e.k}path.reverse();
          const signs=[];for(const m of path){const z=signs[signs.length-1];if(z&&z.i==m.i&&z.what==m.what&&m.what!=0)z.n++;else signs.push({...m,n:1})}return{signs,n:d,looked:dist.size}}
        for(let i=0;i<N;i++)for(const what of[1,-1,0]){const r=this.move(s,i,what);if(typeof r=='string')continue;
          const same=i==l&&what==w&&what!=0,nd=d+(same?0:1),nk=kk(r.s,i,what);
          if(dist.has(nk)&&dist.get(nk)<=nd)continue;dist.set(nk,nd);prev.set(nk,{k,m:{i,what}});(same?cur:nxt).push([r.s,i,what])}
        if(dist.size>cap)return{n:-1,big:true}}
      cur=nxt;nxt=[];d++}
    return{n:-1,looked:dist.size}}
  // can a mistake lock you out? share of reachable states without a way out
  dead(cap=120000){const ids=new Map(),back=[],todo=[this.start],good=[];ids.set(this.key(this.start),0);back.push([]);
    for(let h=0;h<todo.length;h++){const s=todo[h];if(this.done(s))good.push(h);
      for(let i=0;i<this.cars.length;i++)for(const w of[1,-1,0]){const r=this.move(s,i,w);if(typeof r=='string')continue;const k=this.key(r.s);
        let n=ids.get(k);if(n==null){n=todo.length;if(n>cap)return{big:true};ids.set(k,n);todo.push(r.s);back.push([])}back[n].push(h)}}
    const ok=new Uint8Array(todo.length),q=[...good];q.forEach(g=>ok[g]=1);while(q.length)for(const b of back[q.pop()])if(!ok[b]){ok[b]=1;q.push(b)}
    let bad=0;for(const o of ok)bad+=o?0:1;return{states:todo.length,bad}}
}
if(typeof module!='undefined')module.exports={Knot,track,MINDS,CI};
