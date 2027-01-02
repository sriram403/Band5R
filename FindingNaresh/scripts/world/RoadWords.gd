class_name RoadWords
extends RefCounted
## What drivers say about what just happened between them and the players (the user, 2026-12-25: "when they hit you,
## drive by you, overtake you, you overtake them and so many different scenarios ... we need dialogue and intelligence
## on that"). RoadTalk notices it, this puts it in the driver's own words.
## Whole phrases filled in from what is true right now: {do}: what the one on foot does ("crouching"), {w}: the weather
## (" in this snow", or nothing), {thing}: what they carry ("that wheel"), {mine}: what he drives ("truck"). Swearing is at the driving and the situation, never at who somebody is.
## AGAIN: the same thing a second time from the same driver: short, he remembers having said it. After that: nothing.

const M := TrafficCar.Mind

const LINES := {
	# he goes past the players' van
	"overtakes": {
		M.PASSIVE: ["Just getting past you!", "Have a good trip!", "Sorry, I'm in a bit of a hurry.", "Nice van!", "Bye, drive safe!"],
		M.CAREFUL: ["Sorry, just getting past!", "Please don't speed up now.", "OK, quick, quick, quick.", "I hate overtaking.", "Stay there, stay there..."],
		M.CARELESS: ["oh, nice van", "bye", "wait, was that my exit", "why is that van so slow", "am i even allowed to overtake here"],
		M.ARROGANT: ["Finally.", "Too slow.", "Some of us have places to be.", "Get a real car.", "That's how you drive."],
		M.AGGRESSIVE: ["LEARN TO FUCKING DRIVE!", "GET OUT OF THE WAY!", "MY GRANDMA DRIVES FASTER THAN YOU!", "MOVE IT!", "ABOUT FUCKING TIME!", "GET THAT PIECE OF SHIT OFF THE ROAD!"],
	},
	# the van goes past him
	"overtaken": {
		M.PASSIVE: ["Go ahead, I'm not in a hurry.", "Someone's in a hurry.", "OK, you go first.", "Bye!", "That old van is quick!"],
		M.CAREFUL: ["That was way too close.", "Please be careful!", "Why is everybody in such a hurry?", "OK, just go. Go.", "Oh God, can they see me?"],
		M.CARELESS: ["huh, where did they come from", "whoa, fast van", "did they just pass me", "ok, bye", "am i that slow"],
		M.ARROGANT: ["In that thing? Seriously?", "I let you pass. Remember that.", "Wow. A van. Really.", "Go on then. See you at the next bend.", "I wasn't even trying."],
		M.AGGRESSIVE: ["OH NO YOU DON'T!", "DID A FUCKING VAN JUST PASS ME?!", "YOU WANT TO RACE?! COME ON!", "GET BACK HERE!", "ARE YOU SHITTING ME?!"],
	},
	# ... after he told them to go past (RoadTalk): he got what he asked for, however fast
	"let_past": {
		M.PASSIVE: ["There you go! Bye!", "Thanks! Have a good trip!", "That's better. Bye!"],
		M.CAREFUL: ["Oh good. Thank you!", "Thanks. Bye!", "OK, that's better. Thank you."],
		M.CARELESS: ["ok, thanks, bye", "there they go. bye", "nice, bye"],
		M.ARROGANT: ["Good. Bye.", "Thank you. Finally some peace.", "There. Was that so hard? Bye."],
		M.AGGRESSIVE: ["THANK YOU! BYE!", "FINALLY! OFF YOU GO!"],
	},
	# ... far too fast
	"speeding": {
		M.PASSIVE: ["Hey, slow down!", "Whoa, that's too fast!", "Slow down, you'll hurt somebody!", "Where's the fire?", "Easy! It's not a race!"],
		M.CAREFUL: ["That's way too fast!", "They're going to kill somebody!", "Slow down! Please!", "Oh my God, they're crazy.", "I almost got hit!"],
		M.CARELESS: ["whoa", "that van is flying", "ok, that was fast", "what was that", "they're gonna crash lol"],
		M.ARROGANT: ["Idiots.", "They'll be in a ditch in five minutes.", "Good luck stopping that thing.", "And they gave you a licence?", "Slow down. You're not that good."],
		M.AGGRESSIVE: ["WHAT THE FUCK WAS THAT?!", "ARE YOU TRYING TO KILL ME?!", "SLOW THE FUCK DOWN!", "ARE YOU CRAZY?!", "YOU'RE GOING TO KILL SOMEBODY, DAMN IT!"],
	},
	# he is stuck behind the van, which crawls along
	"slow": {
		M.PASSIVE: ["It's fine, I've got time.", "Are you two OK up there?", "No rush. Drive how you like.", "Maybe they're lost.", "Well, at least I can look around."],
		M.CAREFUL: ["Why are they so slow?", "Is something wrong with their van?", "Should I overtake? No. No, I'll wait.", "I hope they're not breaking down.", "Slow is fine. Slow is safe."],
		M.CARELESS: ["are we even moving", "ok, i can text then", "why are we so slow", "did they fall asleep", "is there traffic or is it just them"],
		M.ARROGANT: ["Can you go any slower?", "I could walk faster than this.", "Are you even trying to drive?", "I don't have all day.", "Pull over and let me pass."],
		M.AGGRESSIVE: ["DRIVE, DAMN IT!", "MOVE THAT PIECE OF SHIT!", "GO! GO! WHAT ARE YOU WAITING FOR?!", "COME ON! HIT THE FUCKING GAS!", "I'M GOING TO BE LATE BECAUSE OF YOU!"],
	},
	# the van sits on his bumper
	"close_behind": {
		M.PASSIVE: ["Hey, you're a bit close.", "Just go past if you're in a hurry.", "Give me some room, please.", "If I brake now, you'll hit me.", "Easy, I'm going as fast as I can."],
		M.CAREFUL: ["They're so close! Why are they so close?", "Please back off a bit!", "What do they want from me?", "What if I have to brake?", "I can't go any faster, sorry!"],
		M.CARELESS: ["is that van following me", "whoa, they're close", "do i know them", "just go past me, i don't care", "what do they want"],
		M.ARROGANT: ["Back off.", "Hit my car and you'll pay for it.", "If you're in such a hurry, go past.", "I'm not going faster just for you.", "Keep your distance."],
		M.AGGRESSIVE: ["GET OFF MY ARSE!", "BACK THE FUCK OFF!", "DO YOU WANT TO SIT ON MY LAP?!", "KEEP PUSHING AND I'LL HIT THE BRAKES!", "WHAT'S YOUR PROBLEM?!"],
	},
	# the van comes at him on his side of the road
	"wrong_side": {
		M.PASSIVE: ["Hey! You're on the wrong side!", "Whoa, whoa, move over!", "Watch out! Wrong side!", "Other side! Go to the other side!"],
		M.CAREFUL: ["Wrong side! You're on the wrong side!", "They're coming right at me!", "Oh God, oh God, oh God!", "Move over! Please move over!"],
		M.CARELESS: ["wait, is that my side or theirs", "uh, van. van!", "um, you're on my side", "oh shit, they're coming at me"],
		M.ARROGANT: ["You're in my lane. Move.", "Wrong side, genius.", "I'm not moving. You move.", "Do you even know how to drive?"],
		M.AGGRESSIVE: ["WRONG SIDE, YOU IDIOT!", "GET OUT OF MY LANE!", "OPEN YOUR FUCKING EYES!", "GET ON YOUR OWN FUCKING SIDE!", "WHAT THE FUCK ARE YOU DOING?!"],
	},
	# ... and he speeds up at them
	"chicken": {
		M.ARROGANT: ["I'm not moving.", "Let's see who moves first.", "You'll move. They always do.", "Go on. Try me."],
		M.AGGRESSIVE: ["COME ON THEN! COME ON!", "I'M NOT MOVING! ARE YOU?!", "YOU WANT TO PLAY?! LET'S PLAY!", "YOU MOVE! I'M NOT FUCKING MOVING!", "LET'S SEE HOW BRAVE YOU ARE!"],
	},
	# he had to go off the road for them
	"swerved": {
		M.PASSIVE: ["That was close! Stay on your side!", "I'm OK! Just watch where you're going!", "Phew. Nobody got hurt.", "Hey, you pushed me off the road!"],
		M.CAREFUL: ["I almost died!", "My hands are shaking.", "They pushed me off the road!", "I can't do this. I want to go home."],
		M.CARELESS: ["why am i in a field", "ok, that was scary", "did i fall asleep", "whoa, they almost hit me"],
		M.ARROGANT: ["Are you out of your mind?", "You're paying for the car wash.", "Great. Now there's mud on my {mine}.", "Who gave you a licence?"],
		M.AGGRESSIVE: ["YOU PUSHED ME OFF THE FUCKING ROAD!", "ARE YOU FUCKING CRAZY?!", "I'LL REMEMBER THAT VAN!", "YOU ALMOST KILLED ME, YOU IDIOT!"],
	},
	# stuck, the players are there and do nothing: some call for help, some make fun of them
	"call": {
		M.PASSIVE: ["Hey! Can you help us out?", "Could you help us? We're all stuck!", "Hello! Can you tell them to move?", "We need some help here!"],
		M.CAREFUL: ["Excuse me, can you help us, please?", "Please, we're stuck! Can you do something?", "Can somebody help? I don't know what to do!", "I've been stuck here forever. Please help!"],
		M.CARELESS: ["hey, can you guys help", "um, help? anyone?", "we're kinda stuck here", "can one of you tell him to move"],
		M.ARROGANT: ["You two. Do something.", "Are you just going to stand there?", "Hey, you. Make them move.", "Enjoying the show? Come and help."],
		M.AGGRESSIVE: ["DON'T JUST STAND THERE! DO SOMETHING!", "HEY, YOU TWO! HELP US, DAMN IT!", "WHAT ARE YOU LOOKING AT?! HELP US!", "SOMEBODY MOVE THESE FUCKING CARS!"],
	},
	# ... and sit in their van meanwhile
	"call_van": {
		M.PASSIVE: ["Hello in the van! Can you help us?", "Hey, could you get out and help us?", "You in the van! We're all stuck here!"],
		M.CAREFUL: ["Excuse me, you in the van! Please help!", "Could you get out and help us, please?", "Please don't just sit in your van!"],
		M.CARELESS: ["hey van, we're kinda stuck here", "are you just gonna sit in there", "um, van people? help?"],
		M.ARROGANT: ["Comfortable in your van? Get out and help.", "You two in the van. Do something.", "Get out of that van and sort this out."],
		M.AGGRESSIVE: ["GET OUT OF YOUR VAN AND HELP US!", "HEY, VAN! DO SOMETHING, DAMN IT!", "ARE YOU JUST GOING TO SIT IN THERE?!"],
	},
	# ... and drive past them all
	"left": {
		M.PASSIVE: ["Oh, you're leaving? OK. Drive safe.", "Hey, wait! We're still stuck here!", "You could have helped us, you know.", "OK, bye then."],
		M.CAREFUL: ["Please don't leave us here!", "Wait! Come back!", "No, no, no, don't go!", "What are we going to do now?"],
		M.CARELESS: ["wait, you can just drive round?", "oh. ok, bye", "why didn't i think of that", "lucky them"],
		M.ARROGANT: ["Sure. Just leave. Very nice.", "Off they go. Thanks for nothing.", "Of course they only think of themselves.", "Ha. Good luck with that old thing."],
		M.AGGRESSIVE: ["OH, NICE! JUST FUCK OFF, THEN!", "THANKS FOR NOTHING!", "HA! HOPE YOU GET A FLAT!", "YEAH, JUST LEAVE US HERE, ARSEHOLES!"],
	},
	# he overtakes somebody and comes at the van himself
	"my_fault": {
		M.PASSIVE: ["Sorry! Sorry! My mistake!", "Oh no, I didn't see you!", "My fault! I'm going back!", "Sorry, I thought I had more room!"],
		M.CAREFUL: ["Oh no, oh no, oh no!", "I'm sorry! I'm sorry!", "I shouldn't have done that!", "Go back, go back, go back!"],
		M.CARELESS: ["oh shit, there's a van", "oops, didn't see you", "my bad, my bad", "ok, that was dumb"],
		M.ARROGANT: ["Move over. I'm overtaking.", "You can see I'm coming. Move.", "Relax. There's enough room.", "What? I had time."],
		M.AGGRESSIVE: ["MOVE OVER! I'M COMING THROUGH!", "BRAKE! BRAKE, DAMN IT!", "OH SHIT! MOVE! MOVE!", "GET OUT OF THE WAY!"],
	},
	# the van honked at him
	"honked": {
		M.PASSIVE: ["Hi! Everything OK?", "Yes, I heard you.", "Is something wrong with my {mine}?", "What is it? Did I do something?"],
		M.CAREFUL: ["What? What did I do?", "Oh! Sorry! Sorry!", "Don't do that! You scared me!", "Is that for me? What's wrong?"],
		M.CARELESS: ["was that for me", "what", "ok, ok, i heard you", "do i know you"],
		M.ARROGANT: ["Yes, I can hear you.", "Honk again. See if I care.", "What do you want?", "Now I'm going even slower."],
		M.AGGRESSIVE: ["WHAT?! WHAT DO YOU WANT?!", "HONK AT ME AGAIN! I DARE YOU!", "I'VE GOT A HORN TOO, YOU KNOW!", "SHUT THE FUCK UP!", "STOP FUCKING HONKING!"],
	},
	# the van ran into him: a touch, a real crash
	"touched": {
		M.PASSIVE: ["Hey, careful! You hit me.", "It's OK, nothing's broken.", "Watch it, please!", "That was my {mine}!"],
		M.CAREFUL: ["You hit my {mine}!", "Oh no, is there a scratch?", "Please be careful! This isn't my {mine}!", "What was that? Did you just hit me?"],
		M.CARELESS: ["hey, did you just hit me", "ow. what was that", "dude, my {mine}", "um, that was me you hit"],
		M.ARROGANT: ["You just hit my {mine}.", "If that's a scratch, you're paying.", "Hands off my {mine}.", "Learn to brake."],
		M.AGGRESSIVE: ["THAT'S MY FUCKING {mine}!", "DID YOU JUST HIT ME?!", "USE YOUR FUCKING BRAKES!", "WATCH WHERE YOU'RE GOING!", "TOUCH MY {mine} AGAIN! I DARE YOU!"],
	},
	"crashed": {
		M.PASSIVE: ["Oh my God. Is everybody OK?", "I'm OK. Are you OK?", "Well, that's my {mine} gone.", "What happened? Are you hurt?"],
		M.CAREFUL: ["My {mine}! Oh no, my {mine}!", "I'm shaking. I can't stop shaking.", "Oh God, what do I do now?", "My dad is going to kill me."],
		M.CARELESS: ["whoa. was that me?", "mum is going to kill me", "ok, that's bad", "is my phone ok"],
		M.ARROGANT: ["Do you know what this {mine} costs?", "You're paying for this. All of it.", "I'm calling my lawyer.", "Look what you did. Look at it."],
		M.AGGRESSIVE: ["WHAT THE FUCK IS WRONG WITH YOU?!", "LOOK AT MY {mine}! LOOK AT IT!", "WHO TAUGHT YOU TO DRIVE?!", "YOU WRECKED MY FUCKING {mine}!", "ARE YOU HAPPY NOW?!"],
	},
	# he goes past somebody on foot beside the road
	"passes": {
		M.PASSIVE: ["Hello!", "Hi there! Are you OK?", "Be careful out here!", "Aren't you cold?"],
		M.CAREFUL: ["Please stay off the road!", "Oh, there's somebody there. Slow down.", "They must be freezing.", "Please don't run in front of me."],
		M.CARELESS: ["was that a person", "oh, hi", "who walks out here", "where are they going"],
		M.ARROGANT: ["No, I'm not giving you a lift.", "Who walks out here?", "Stay away from my {mine}.", "Get a car."],
		M.AGGRESSIVE: ["WHAT ARE YOU LOOKING AT?!", "STAY OFF THE ROAD!", "GET A FUCKING CAR!", "WHO THE HELL WALKS OUT HERE?!"],
	},
	# ... who carries something: {thing}: "that wheel"
	"carries": {
		M.PASSIVE: ["Do you need a hand with {thing}?", "Careful with {thing}{w}!", "{thing} looks heavy. Are you OK?"],
		M.CAREFUL: ["Please don't drop {thing} on the road!", "Why are they carrying {thing}{w}?", "Careful with {thing}, please!"],
		M.CARELESS: ["lol, where are you going with {thing}", "is that person carrying {thing}", "nice. what's {thing} for"],
		M.ARROGANT: ["Keep {thing} away from my {mine}.", "Where did you steal {thing}?", "Carrying {thing}{w}. Sure."],
		M.AGGRESSIVE: ["DON'T YOU DARE DROP {thing}!", "WHAT THE HELL DO YOU NEED {thing} FOR?!", "KEEP {thing} OFF THE ROAD!"],
	},
	# ... who stands beside their own van
	"by_van": {
		M.PASSIVE: ["Is your van OK?", "Need help with the van?", "Good luck with the van!"],
		M.CAREFUL: ["Oh no, did their van break down?", "I hope that van still drives.", "Careful, stay close to your van!"],
		M.CARELESS: ["is that van dead", "cool van", "does that thing even drive"],
		M.ARROGANT: ["You call that a van?", "Buy a new one.", "Broken down? What a surprise."],
		M.AGGRESSIVE: ["WHO PARKS A VAN THERE?!", "GET THAT WRECK FIXED!", "NICE PLACE TO PARK, IDIOTS!"],
	},
	# ... who does something odd: {do}
	"odd": {
		M.PASSIVE: ["Hey, why are you {do}{w}?", "Are you OK? You're {do}{w}.", "Do you need help? Why are you {do}?", "Haha, why are you {do}{w}?"],
		M.CAREFUL: ["Why is somebody {do}{w}?", "Why are they {do}? Should I stop?", "Somebody's {do}{w}. Just keep driving.", "Are they OK? They're {do}{w}."],
		M.CARELESS: ["lol, why are you {do}{w}", "wait, are they {do}", "did i just see someone {do}", "someone's {do}{w} haha"],
		M.ARROGANT: ["Why are you {do}{w}?", "Look at that. {do}{w}.", "Don't you have a job? You're {do}.", "Great. Somebody's {do}{w}."],
		M.AGGRESSIVE: ["WHY THE FUCK ARE YOU {do}{w}?!", "WHAT ARE YOU DOING?! WHY ARE YOU {do}?!", "STOP {do}, YOU IDIOT!", "WHO THE HELL IS {do}{w}?!"],
	},
	# ... who stands on the road: he has to swing round them
	"in_road": {
		M.PASSIVE: ["Hey, get off the road!", "Careful! I almost hit you!", "Watch out! There are cars here!", "Please don't stand there, it's dangerous!"],
		M.CAREFUL: ["Oh God, I almost hit you!", "Get off the road, please!", "Why are you on the road?!", "Please move! You'll get hurt!"],
		M.CARELESS: ["whoa, person", "oh shit, didn't see you", "dude, you're on the road", "that was close"],
		M.ARROGANT: ["Get off the road.", "Are you trying to get killed?", "I nearly had you on my windscreen.", "This is a road. Go away."],
		M.AGGRESSIVE: ["GET OFF THE FUCKING ROAD!", "DO YOU WANT TO DIE?!", "NEXT TIME I WON'T STOP!", "ARE YOU FUCKING STUPID?! MOVE!"],
	},
	# he hit somebody or the van; the kind say sorry, the others run
	"hit_person": {
		M.PASSIVE: ["Oh my God, I'm so sorry! Are you OK?", "Are you hurt? I'm so sorry!", "I didn't see you! I'm so sorry!", "Oh no! Can you get up?"],
		M.CAREFUL: ["Oh God, sorry! Are you hurt?", "I hit somebody! Oh God, I hit somebody!", "I'm sorry! I'm so, so sorry!", "Please be OK, please be OK!"],
		M.CARELESS: ["omg sorry!! i didn't see you", "oh no, oh no. are you ok??", "shit, sorry! i was on my phone", "omg are you alive"],
		M.ARROGANT: ["Oh shit. Nobody saw that.", "You walked in front of me!", "Not my fault. I'm leaving.", "Shit. Just drive. Just drive."],
		M.AGGRESSIVE: ["OH SHIT! OH SHIT! GO! GO!", "FUCK! FUCK! DRIVE!", "I TOLD YOU TO MOVE! OH SHIT!", "I DIDN'T DO ANYTHING! GO!"],
	},
	"hit_van": {
		M.PASSIVE: ["Oh no, your van! I'm so sorry!", "That was my fault! Sorry!", "Sorry! Is anybody hurt?", "I'm sorry, I didn't brake in time!"],
		M.CAREFUL: ["I hit your van! I'm so sorry!", "Oh no, is it broken? I'm sorry!", "Sorry! I'll pay for it!", "I'm so sorry! Please don't be angry!"],
		M.CARELESS: ["oops. sorry about the van", "omg sorry, i was on my phone", "shit, sorry, my bad", "oh no. does it still drive"],
		M.ARROGANT: ["Oh shit. I'm gone.", "It looked like that before.", "It's an old van anyway.", "They stopped for no reason. Not my fault."],
		M.AGGRESSIVE: ["OH SHIT, THEIR VAN! GO! GO!", "WHY WAS IT FUCKING THERE?!", "NOT MY FAULT! NOT MY FAULT!", "SHIT! JUST DRIVE!"],
	},
	# a snowball hit his car (SnowYard, P2's home)
	"snowball": {
		M.PASSIVE: ["Haha! Good throw!", "Hey! I had just washed that!", "OK, you got me!", "I used to do that too!"],
		M.CAREFUL: ["What was that?! What was that?!", "Something hit the {mine}!", "Oh God, is it hailing?", "Please don't throw things at cars!"],
		M.CARELESS: ["huh, it's snowing", "did a bird just hit me", "what was that thud", "lol, snowball"],
		M.ARROGANT: ["That's going on your bill.", "Very funny. How old are you?", "Do you know what this paint costs?", "Grow up. Seriously."],
		M.AGGRESSIVE: ["WHO THREW THAT?!", "DO THAT AGAIN! I DARE YOU!", "I'LL PUT YOU IN THAT SNOW!", "MY {mine}! MY FUCKING {mine}!"],
	},
	# a snowball as big as his car came down the mountain onto it (GiantSnowball)
	"giant": {
		M.PASSIVE: ["Wow! Where did that come from?!", "Haha! That was HUGE!", "OK. Wow. I'm awake now."],
		M.CAREFUL: ["Avalanche! Avalanche!", "Oh God! Oh God! What was that?!", "I knew it. I knew this road was dangerous!"],
		M.CARELESS: ["whoa", "where did the road go", "uh, there's a lot of snow on my {mine}"],
		M.ARROGANT: ["Are you insane?! That's my {mine}!", "Who did this? I want a name!", "Somebody is paying for this!"],
		M.AGGRESSIVE: ["WHAT THE FUCK WAS THAT?!", "WHO ROLLED THAT?! WHO?!", "MY {mine}! ARE YOU KIDDING ME?!"],
	},
	"giant_told": {
		M.PASSIVE: ["A giant snowball hit me! I'm serious!", "Look up when you drive there! Snowballs, this big!"],
		M.CAREFUL: ["Don't go up there! It rolls down at you!", "Watch the slope! Something huge came down!"],
		M.CARELESS: ["a snowball ate my {mine}", "dude, the snowballs up there are huge"],
		M.ARROGANT: ["Some idiot is rolling snowballs down that hill.", "See my roof? Somebody up there did that."],
		M.AGGRESSIVE: ["SOMEBODY DROPPED A MOUNTAIN ON ME!", "SEE THIS SNOW?! I'LL FIND WHOEVER DID THIS!"],
	},
	# ... and further on he meets the players' van
	"snowed": {
		M.PASSIVE: ["Watch out, somebody's throwing snowballs!", "They got me with a snowball! Haha!", "Good aim, whoever lives up there!"],
		M.CAREFUL: ["Be careful! They throw things up there!", "Is there still snow on my {mine}?", "Somebody attacked me with a snowball!"],
		M.CARELESS: ["is there something on my {mine}", "some kid got me with a snowball", "why is there snow on only my {mine}"],
		M.ARROGANT: ["Somebody up there needs a job.", "Snowballs. At my {mine}. Unbelievable.", "If that's a friend of yours, you're paying."],
		M.AGGRESSIVE: ["SOME IDIOT IS THROWING SNOWBALLS!", "WHO THROWS SNOWBALLS AT A FUCKING {mine}?!", "IS THAT YOUR FRIEND WITH THE SNOWBALLS?!"],
	},
	# a bathtub with somebody in it comes down the mountain and over the road (LongSlide)
	"tub": {
		M.PASSIVE: ["Was that a bathtub?!", "Haha! Did you see that?!", "Hey! Are you OK in there?!", "Now I've seen everything!"],
		M.CAREFUL: ["Oh God! There's somebody in that!", "A bathtub! That's a bathtub!", "Stop! Stop! You'll get killed!", "Please tell me that's not a bathtub."],
		M.CARELESS: ["was that a bathtub", "ok, i need more sleep", "did that guy have a brush", "lol what"],
		M.ARROGANT: ["A bathtub. On a public road.", "Do you have a licence for that?", "Is there even a brake on that thing?", "I have right of way. Even over a bathtub."],
		M.AGGRESSIVE: ["WHAT THE FUCK WAS THAT?!", "IS THAT A FUCKING BATHTUB?!", "GET THAT TUB OFF THE ROAD!", "ARE YOU OUT OF YOUR MIND?!"],
	},
	"sledge": {
		M.PASSIVE: ["Whoa! Nice jump!", "Haha! I want a go too!", "Careful! There are cars here!"],
		M.CAREFUL: ["Oh God, I almost hit you!", "There's a road here! A road!", "Somebody stop them!"],
		M.CARELESS: ["did somebody just fly past", "whoa", "is that a car bonnet"],
		M.ARROGANT: ["This is a road, not a playground.", "Of course. A sledge. Why not.", "Find another hill."],
		M.AGGRESSIVE: ["WATCH THE FUCKING ROAD!", "DO YOU WANT TO DIE?!", "THERE ARE CARS HERE, YOU IDIOT!"],
	},
	# ... and further on he meets the players' van
	"tub_told": {
		M.PASSIVE: ["Somebody just flew over me in a bathtub!", "Watch out, there's a bathtub coming down!", "You won't believe what I just saw!"],
		M.CAREFUL: ["Be careful! There's somebody in a bathtub up there!", "A bathtub! Over the road! I'm not making this up!", "I almost hit a bathtub. A bathtub!"],
		M.CARELESS: ["did you guys see the bathtub too", "there's a guy in a bathtub up there", "i think i saw a bathtub"],
		M.ARROGANT: ["Is that your friend in the bathtub?", "Somebody is up there in a bathtub. Of course.", "I was overtaken by a bathtub. Don't ask."],
		M.AGGRESSIVE: ["SOME IDIOT IS DRIVING A BATHTUB!", "A BATHTUB! A FUCKING BATHTUB!", "IS THAT YOUR FRIEND IN THE BATHTUB?!"],
	},
	# he runs and the players come after him
	"chased": {
		M.ARROGANT: ["Are they following me?", "Stop following me.", "It was one little bump. Go home.", "Leave me alone or I'm calling the police."],
		M.AGGRESSIVE: ["SHIT! THEY'RE BEHIND ME!", "LEAVE ME ALONE! IT WAS AN ACCIDENT!", "WHY ARE THEY STILL THERE?!", "STOP FUCKING FOLLOWING ME!"],
	},
	# the van's indicator (VanSignal): it wants onto the road and he stops for it
	"let_in": {
		M.PASSIVE: ["After you! Go on!", "Go ahead, I'll wait!", "Come on out, I'll wait."],
		M.CAREFUL: ["You can go. I'll wait.", "OK, go. Quickly, please.", "I see you. Go on."],
		M.CARELESS: ["whoa! ok, go, go", "oh shit, you're coming out. go", "didn't see you! go on"],
	},
	# ... and he won't
	"not_you": {
		M.ARROGANT: ["Not in front of me.", "You can wait.", "Behind me. Not in front."],
		M.AGGRESSIVE: ["NOT IN FRONT OF ME!", "DON'T YOU FUCKING DARE!", "STAY THERE! I'M COMING THROUGH!"],
	},
	# it drives before him and blinks right
	"turns": {
		M.PASSIVE: ["Turning right? Take your time.", "I see your blinker. No rush."],
		M.CAREFUL: ["They're turning. I'll stay back.", "OK, blinker. Keep back."],
		M.CARELESS: ["oh, you're turning", "ah, blinker. ok"],
		M.ARROGANT: ["Then turn. Today.", "Nice blinker. Now turn."],
		M.AGGRESSIVE: ["TURN, THEN!", "I SEE YOUR BLINKER! TURN!"],
	},
	# ... or left
	"pulls_over": {
		M.PASSIVE: ["Going left? Take your time.", "I see your blinker. No rush."],
		M.CAREFUL: ["They're going left. I'll stay back.", "OK, blinker. Keep back."],
		M.CARELESS: ["oh, you're going left", "ah, blinker. ok"],
		M.ARROGANT: ["Then get off the road.", "Go left, then. I'm waiting."],
		M.AGGRESSIVE: ["GET OFF THE ROAD, THEN!", "GO LEFT, THEN! MOVE!"],
	},
	"still_on": {
		M.PASSIVE: ["Your blinker's still on!", "Hey, you left your blinker on!"],
		M.CAREFUL: ["Your blinker's still on! Are you turning?", "Excuse me, your blinker's on!"],
		M.CARELESS: ["your blinker's still on", "um, blinker?"],
		M.ARROGANT: ["Your blinker's still on. Genius.", "Turn that blinker off."],
		M.AGGRESSIVE: ["TURN OFF THAT FUCKING BLINKER!", "YOUR BLINKER'S STILL ON!"],
	},
	"no_blinker": {
		M.PASSIVE: ["Hey, use your blinker!", "A blinker would be nice!"],
		M.CAREFUL: ["You didn't use your blinker!", "Blinker! Please use your blinker!"],
		M.CARELESS: ["whoa, no blinker?", "um, where was your blinker"],
		M.ARROGANT: ["Is your blinker broken?", "That van has a blinker, you know."],
		M.AGGRESSIVE: ["EVER HEARD OF A BLINKER?!", "USE YOUR FUCKING BLINKER!"],
	},
	"wrong_blinker": {
		M.PASSIVE: ["Hey, that was the wrong blinker!", "You blinked the other way!"],
		M.CAREFUL: ["But you blinked the other way!", "Wrong blinker! That was close!"],
		M.CARELESS: ["wait, you blinked the other way", "uh, wrong blinker"],
		M.ARROGANT: ["Wrong blinker. Well done.", "Other way, genius. You blinked the other way."],
		M.AGGRESSIVE: ["YOU BLINKED THE OTHER WAY, YOU IDIOT!", "WRONG FUCKING BLINKER!"],
	},
	# it stands with its hazard lights on
	"hazards": {
		M.PASSIVE: ["Are you all right?", "Everything OK? Need help?"],
		M.CAREFUL: ["Oh no, did you break down?", "Hazards. I'll go slowly."],
		M.CARELESS: ["oh, hazards. you ok?", "why's that van blinking"],
	},
	# out of a jam and on his way: he still thinks about it. To himself, no question to the players
	"after": {
		M.PASSIVE: ["Finally. I just want to go home.", "OK, that took a while.", "I hope everybody gets home OK.", "My dinner is cold by now."],
		M.CAREFUL: ["I'm never driving here again.", "OK. It's over. Breathe.", "That was awful.", "I need to sit down when I get home."],
		M.CARELESS: ["what happened there? why was there traffic, idk", "wait, was that my fault", "ok, where was i going", "so was there an accident or what"],
		M.ARROGANT: ["An hour of my life. Gone.", "Nobody here can drive. Nobody.", "Next time I'm taking the train.", "All that for one stupid corner."],
		M.AGGRESSIVE: ["WHAT THE FUCK WAS THAT ALL ABOUT?!", "WHY WAS THERE EVEN TRAFFIC?!", "I HATE THIS FUCKING ROAD!", "FINALLY! I'M SO FUCKING LATE!"],
	},
}

## The second time.
const AGAIN := {
	"chicken": ["", "", "", "Again? I'm still not moving.", "AGAIN?! COME ON THEN!"],
	"swerved": ["Off the road again!", "Not again! Please!", "in the field again", "Again? Seriously?", "AGAIN?! ARE YOU KIDDING ME?!"],
	"call": ["Hey, we're still stuck!", "Please? Anybody?", "still stuck here", "Still just watching? Great.", "ARE YOU STILL JUST WATCHING?!"],
	"call_van": ["Hello, van? Still stuck here!", "Please, you in the van? Anybody?", "still stuck here, van people", "Still sitting in your van? Great.", "ARE YOU STILL SITTING IN THAT VAN?!"],
	"carries": ["Still carrying {thing}?", "They still have {thing}...", "still got {thing} lol", "Still carrying {thing}. Wow.", "YOU'VE STILL GOT {thing}?!"],
	"left": ["There they go again.", "They're leaving us again!", "bye again", "Leaving again. Of course.", "YOU'RE LEAVING AGAIN?!"],
	"overtakes": ["Me again! Bye!", "Sorry, me again!", "oh, same van", "Stay behind me this time.", "AND STAY BEHIND ME!"],
	"overtaken": ["There they go again.", "Oh no, them again.", "that van again", "You again?", "YOU AGAIN?!"],
	"slow": ["Still slow, but OK.", "Why are they still so slow?", "still behind that van", "Still slow. Great.", "STILL?! COME ON!"],
	"close_behind": ["You're still very close.", "They're still there!", "they're still there", "Still there? Back off.", "STILL ON MY ARSE?!"],
	"wrong_side": ["Wrong side again!", "Not again!", "uh, van again", "Wrong side. Again.", "AGAIN?! WRONG FUCKING SIDE!"],
	"honked": ["I heard you the first time.", "I said sorry!", "yeah, hi", "Yes. We all heard it.", "SHUT THE FUCK UP!"],
	"touched": ["Hey, you hit me again!", "You did it again!", "ow. again", "That's twice now. You're paying.", "AGAIN?! ARE YOU SERIOUS?!"],
	"crashed": ["Oh no, not again. Are you OK?", "Why does this keep happening?", "again??", "Again? Are you doing this on purpose?", "AGAIN?! WHAT IS YOUR PROBLEM?!"],
	"snowball": ["Haha! Again?", "Again! They did it again!", "snowing again", "That's twice. I'm counting.", "AGAIN?! ARE YOU FUCKING KIDDING ME?!"],
	"giant": ["Another one?! Haha!", "Not again! Not again!", "ok, two now", "Twice. You did this twice.", "AGAIN?! I'M COMING UP THERE!"],
	"passes": ["Still walking? Take care!", "They're still out here.", "same person again", "You're still here?", "YOU'RE STILL HERE?!"],
	"odd": ["You're still {do}?", "They're still {do}...", "still {do} lol", "Still {do}. Wow.", "YOU'RE STILL {do}?!"],
	"in_road": ["You're on the road again!", "Please, not the road again!", "on the road again, dude", "Off the road. Again.", "GET OFF THE FUCKING ROAD! AGAIN!"],
}

## Words that tell the van to go past: whoever said them doesn't complain when it does.
const INVITES := ["go past"]


static func invites(words: String) -> bool:
	return INVITES.any(func(t: String) -> bool: return words.to_lower().contains(t))


const FRESH := 40                ## lines that nobody near may use again

static var _spoken: Array[String] = []


## `turn` 0: the first time this driver speaks of it, 1: the second. "" when he has nothing (new) to say.
static func line(mind: int, about: String, turn := 0, doing := "", weather := "", mine := "car") -> String:
	var from: Array = []
	if turn == 0:
		from = (LINES[about] as Dictionary).get(mind, [])
	elif turn == 1 and AGAIN.has(about):
		from = [AGAIN[about][mind]]
	if from.is_empty():
		return ""
	var left := from.filter(func(t: String) -> bool: return not t in _spoken)
	var t: String = (left if not left.is_empty() else from).pick_random()
	_spoken.append(t)
	if _spoken.size() > FRESH:
		_spoken.pop_front()
	return fill(mind, t, doing, weather, mine)


static func fill(mind: int, t: String, doing: String, weather: String, mine := "car") -> String:
	var thing := doing.trim_prefix("carrying ")
	var s := t.replace("{do}", doing).replace("{w}", weather).replace("{mine}", mine).replace("{thing}", thing if thing != "" else "that thing")
	if mind == M.AGGRESSIVE:
		return s.to_upper()
	return s if mind == M.CARELESS else s.left(1).to_upper() + s.substr(1)
