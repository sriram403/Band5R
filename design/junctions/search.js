const {Knot,track,MINDS}=require('./knot.js');
const seed=+process.argv[2]||1,secs=+process.argv[3]||60,NC=+process.argv[4]||5,minds=(process.argv[5]||'').split(',').filter(Boolean),wrong=+(process.argv[6]??1);
let x=seed*7919+13;const R=()=>{x=(x*1664525+1013904223)>>>0;return x/4294967296},I=(a,b)=>a+Math.floor(R()*(b-a+1)),P=a=>a[I(0,a.length-1)];
const MW=+(process.argv[7]??1),DEAD=+(process.argv[8]??0);const NW=!!+(process.argv[9]??0);const DIR=[['W','E'],['W','S'],['E','W'],['E','S'],['S','W'],['S','E']];
function car(i){const[f,t]=P(DIR),len=i==0?3:2;let shift=null;if(f!='S'&&R()<.35&&wrong)shift=f=='W'?I(6,10):I(5,9);
  const T=track(f,t,shift,NW),o=[];T.forEach(([a,b],k)=>{if(a>=4&&a<=11&&b<=4&&k>=len)o.push(k)});
  return{from:f,to:t,shift,p:P(o),len,mind:'calm',room:I(0,5)}}
const FREE=+(process.env.FREE??0),WANT=+(process.env.WANT??0);
// how many could simply drive out at the start, whatever their mood
function stuck(c){const k=new Knot(c.map(q=>({...q,mind:'calm'})),NW);let n=0;c.forEach((q,i)=>{const T=k.taken(k.start,i),z=k.cars[i];let ok=true;for(let p=q.p+1;p<=z.end;p++)if(T.has(z.ids[p]))ok=false;n+=ok});return n}
const best=[],t0=Date.now();let n=0;
function rate(c){const k=new Knot(c,NW);if(!k.valid()||k.start.p.some((p,i)=>p!=c[i].p))return null;const free=stuck(c);if(free>FREE)return null;const s=k.solve(undefined,40000);if(s.n<3)return null;
  const backs=s.signs.filter(q=>q.what==-1).length,per={};s.signs.forEach(q=>{if(q.what)per[q.i]=(per[q.i]||0)+1});const twice=Object.values(per).filter(v=>v>1).length;
  const w=c.filter(q=>q.shift!=null).length;
  if(WANT&&s.n>WANT)return null;const phys=new Knot(c.map(q=>({...q,mind:'calm'})),NW).solve(undefined,40000).n;return{phys,score:.6*(phys-c.length)+s.n+backs*.5+twice*1.0-Math.max(0,w-MW)*1.5,n:s.n,backs,twice,s,w}}
function mut(c){c=c.map(q=>({...q}));const i=I(0,c.length-1),r=R();if(r<.35)c[i]={...car(i),mind:c[i].mind};else if(r<.6)c[i].room=I(0,5);else if(r<.85)c[i].p+=P([-1,1]);else{const j=I(0,c.length-1);const m=c[i].mind;c[i].mind=c[j].mind;c[j].mind=m}return c}
while(Date.now()-t0<secs*1000){
  let c,r;do{c=[...Array(NC)].map((_,i)=>car(i));if(process.env.FROM){c=JSON.parse(process.env.FROM);while(c.length<NC)c.push({...car(9),mind:P(MINDS)});for(let z=I(0,3);z>0;z--)c=mut(c)}else{const m=[...minds].sort(()=>R()-.5);c.forEach((q,i)=>q.mind=m[i]||P(['calm','calm','nervous']))}r=rate(c);n++}while(!r&&Date.now()-t0<secs*1000);if(!r)break;
  for(let k=0,T=2;k<1500&&Date.now()-t0<secs*1000;k++,T*=.997){const c2=mut(c);if(c2.some(q=>q.p<0||q.p>17))continue;const r2=rate(c2);if(r2&&(r2.score>=r.score||R()<Math.exp((r2.score-r.score)/T))){c=c2;r=r2;
    if(best.length<8||r.score>best[best.length-1].r.score){const kn=new Knot(c,NW),d=kn.dead(60000);const key=JSON.stringify(c);if(!d.big&&d.bad/d.states<=DEAD&&!best.some(b=>b.key==key)){best.push({key,r,c,d});best.sort((a,b)=>b.r.score-a.r.score);best.length=Math.min(best.length,8)}}}}
}
for(const b of best.slice(0,+(process.env.TOP??2)))console.log(b.r.score.toFixed(1),'signs',b.r.n,'phys',b.r.phys,'backs',b.r.backs,'twice',b.r.twice,'wrong',b.r.w,'states',b.d.states,'dead',b.d.bad,b.key,'\n   ',b.r.s.signs.map(q=>q.i+({1:'+','-1':'-',0:'k'})[q.what]+q.n).join(' '));
