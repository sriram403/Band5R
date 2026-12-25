// node ingame.js <log of t1_three>: asks the solver about every position the game stood in
const {Knot}=require('./knot.js'),fs=require('fs');const p=fs.readFileSync(__dirname+'/page.html','utf8');
const LV=eval('('+/const LV=(\{[\s\S]*?\n\s*\{from[\s\S]*?\]\}\});/.exec(p)[1]+')');
let n=0,bad=0;const seen=new Set();for(const m of fs.readFileSync(process.argv[2],'utf8').matchAll(/STATE (\w+) (\S+) (\S+) (\d)/g)){
 if(seen.has(m[0]))continue;seen.add(m[0]);const l=LV[m[1]=='hardest'?'hard':m[1]],g=new Knot(l.cars,l.narrow);
 const s={p:m[2].split(',').map(Number),awake:m[3].split(',').map(a=>a=='1'),made:m[4]=='1'};g.settle(s);const r=g.solve(s);n++;if(r.n<0){bad++;console.log('NO WAY OUT',m[0])}}
console.log(n+' positions from the game, '+bad+' without a way out');
