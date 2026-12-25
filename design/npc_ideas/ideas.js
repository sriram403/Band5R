const I=(b,n,a,e,f,t,p,lab,lx,ly,an)=>({b,n,a,e,f,t,p,lab,lx,ly,an});
const IDEAS=[
I('C','Look Again',9,8,10,'He is still pointing at the white car when it leaves. He glances over, his arm sinks: "Oh. It\'s gone."',1,'1 Look again',0,0),
I('C',"Grandmother's Footsteps",10,7,7,'You turn your back and he creeps closer. You turn round and he stands still, studying his nails.'),
I('C','He Never Says It Twice',8,6,10,'A sentence, then a short one, then a shake of the head, then the window shuts.',1,'2 Never twice',0,0),
I('C','Me? Or Him?',9,6,7,'You wave between two cars. One points at his own chest: "Me?"'),
I('C',"Honk and I'll Take Longer",8,8,5,'Honked at, the proud one stops and puts his gloves on, one finger at a time.'),
I('C','The Last Look',8,8,10,'Once through, his brake lights glow and an arm comes out, thumb up.',1,'3 Real thanks',0,0),
I('C','Everyone Turns Round',8,9,6,'You head-butt a van. One after another, five heads turn to you.'),
I('C','Two Stories, One Bump',8,6,7,'Two cars touch. Each one blames the other, and you saw who lies.'),
I('C','The Interrupted Life',8,5,8,'Before you came he was wiping his window. He finishes, then looks at you.'),
I('C','The Change of Mind',9,6,5,'He looks at the gap, turns the wheels, stops, looks again, and then goes.'),
I('A','The unfinished accusation',10,7,10,'"That grey car..." It backs clear, he drops the complaint and starts turning.',1),
I('A','The missing half of the sentence',9,8,10,'"Why are you standing in the road?" You crouch. "Now I can barely see you."',1),
I('A','The thank-you gap',10,7,10,'The trucker you helped holds the road open so you can cross. "You too. Go on."',1),
I('A','The vanishing landmark',9,7,9,'In fog: "Where\'s the petrol station gone?" On the way out: "There\'s the sign."'),
I('A','Two hands, two orders',9,8,8,'One of you waves him on, the other back. He holds both palms up.'),
I('A','The witness behind the wheel',9,7,8,'A box lands on the road. Only the driver who saw it turns to the thrower.'),
I('A','The borrowed sightline',9,5,7,'She can\'t see past the truck, so she leans and inches forward until she can.'),
I('A','The honk that dies out',8,8,8,'The queue moves, and the honking stops car by car as the gap reaches them.'),
I('A','The second whistle',9,8,8,'The driver you guided before knows your whistle and looks for your hand.'),
I('A','The complaint changes hands',9,7,9,'"Move that white car!" Its driver points behind him: "Back into what?"'),
I('N','Live Sight-Line Truth',9,9,10,'He looks up from his phone, starts to complain, stops. "Oh. Clear."',1),
I('N','Fill-in-the-blank builder',8,8,10,'"Who dances in fog like this?" The strangest thing always wins.',1),
I('N','Thank-you rituals',9,9,10,'Hazard lights twice, three tiny toots, or one stiff salute: each his own.',1),
I('N','The sensible one and the chaos one',9,7,8,'"Thanks for the help. You might want to grab your friend in the box."'),
I('N','Road regulars',10,6,7,'The driver you saved is at the petrol station later, and knows you.'),
I('N','The silent beat',9,9,7,'He stares at you for almost a second before he says "...Seriously?"'),
I('N','Status see-saw',9,6,7,'The loud one gets stuck in the snow, and his voice gets very small.'),
I('N','Everyone is going somewhere',8,8,8,'"Soup\'s turning to ice in this wind!" Rarely, one has seen Naresh.'),
I('N','Gossip',9,5,7,'One car shouts to the next: "Watch out, box-head\'s up ahead!"'),
I('N','He waved me, not you',9,5,7,'A pushy car steals the gap, and the careful one tells him off.')];

const TEXT={
who:'Ten each from Astra, Neon and me. We worked apart, and <b>all three put the same two ideas in their top three</b>: a driver who notices he was wrong, and sentences that remember what was already said. The upper right corner is best. Point at a mark to read it.',
why:'Nine of the thirty turned out to be the same three ideas, so I joined them. They also fix what you complained about: the truck, the looping lines and the wrong thank-you.',
notdo:'<b>What all three of us advise against:</b> many bubbles on the screen at once. Lots of different lines, yes, but at most two speak at a time, and nobody talks about the weather for no reason. The joke for later is Grandmother\'s Footsteps: the pushy one creeps forward whenever nobody watches him.',
b1:['<b>He looks before he talks.</b> Every sentence ends the moment it stops being true.','<b>The sentence machine</b> with memory, weather and what you are doing.','<b>Thanks that name what you did</b>, from about one driver in three.','<b>Road situations:</b> he hits you, drives by, overtakes, gets overtaken. You asked for these at once, so I start here.','<b>Test:</b> each situation is played in the demo, also the times when he must stay silent. Every possible sentence is printed and read.'],
b2:['<b>The wedding knot at D</b>, with the same drivers.','<b>Grandmother\'s Footsteps</b> for the pushy and the arrogant one.','<b>Road regulars:</b> somebody you helped or annoyed turns up again later.','<b>Who does what:</b> I build the drivers and the knot, Astra checks it as a second pair of eyes, Neon writes extra lines.']};

const TOP=[
{n:'1. He looks again',t:'He knows only what he has seen. If it changed, he notices, is a little embarrassed, and goes.',f:D=>[
 ['He blames the white car.',D.side(20,122,'car2')+D.side(300,122)+D.bub(150,38,"That white car won't move!")+'<path d="M150 88h120" stroke="var(--red)" stroke-width="4" stroke-linecap="round"/>'],
 ['It leaves. He looks over, his arm sinks.',D.face(110,78,'',1)+'<path d="M150 78h70" stroke="var(--ink3)" stroke-width="2" stroke-dasharray="6 6"/>'+'<path d="M300 122h110" stroke="var(--border)" stroke-width="4"/>'+D.bub(270,50,'Oh.')],
 ['He corrects himself and drives.',D.side(200,122,'car2')+D.bub(250,38,"It's gone. My mistake.")+'<path d="M60 108h110M90 92h70" stroke="var(--ink3)" stroke-width="3" stroke-linecap="round"/>']]},
{n:'2. He never says it twice',t:'Built on the spot from what you do, where and in what weather, and he remembers having said it.',f:D=>[
 ['First the whole sentence.',D.side(16,122,'car2')+D.man(330,102)+D.bub(220,34,'Why are you dancing in this snow?')],
 ['Then only the rest of it.',D.side(16,122,'car2')+D.man(330,102,1)+D.bub(170,34,'Still dancing.')],
 ['Then just a look. Stop, and he has something new to say.',D.face(110,78,'cool',-1)+D.man(330,102)+'<path d="M66 60q-10 18 0 36M154 60q10 18 0 36" stroke="var(--ink3)" stroke-width="3" fill="none"/>']]},
{n:'3. Thanks that you earned',t:'Only from somebody you really helped, in his own way, naming what you did. The rudest thank you is the best one.',f:D=>[
 ['You get him out of the knot.',D.side(60,122,'car3')+D.man(330,102,1)],
 ['He is through, slows down, lights on.',D.side(230,122,'car3')+D.man(80,102)+'<rect x="222" y="98" width="9" height="12" fill="var(--red)"/><path d="M212 94l-16-8M210 104h-18M212 114l-16 8" stroke="var(--red)" stroke-width="3" stroke-linecap="round"/>'],
 ['And says it as he is.',D.side(270,122,'car3')+D.man(80,102,1)+D.bub(230,38,"Not bad. Don't let it go to your head.",'black')]]}];
