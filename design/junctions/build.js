// node build.js: puts knot.js into page.html -> junctions.html, and checks the three levels
const fs=require('fs'),{Knot}=require('./knot.js');let p=fs.readFileSync(__dirname+'/page.html','utf8');
const LV=eval('('+/const LV=(\{[\s\S]*?\n\s*\{from[\s\S]*?\]\}\});/.exec(p)[1]+')');
for(const k in LV){const g=new Knot(LV[k].cars,LV[k].narrow),r=g.solve();let q=g.start;for(const m of r.signs)for(let n=0;n<m.n;n++)q=g.move(q,m.i,m.what).s;console.log(k,'valid',g.valid(),'signs',r.n,'solved',g.done(q),g.dead(),r.signs.map(q=>(q.i+1)+({1:'+','-1':'-',0:'k'})[q.what]+q.n).join(' '))}
fs.writeFileSync(__dirname+'/junctions.html',p.replace('/*KNOT*/',()=>fs.readFileSync(__dirname+'/knot.js','utf8')));
