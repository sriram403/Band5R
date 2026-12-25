# Drivers who change their minds

Research proposal by GPT-6.3 Astra, 25 December 2026. No game run or performance measurements. The scenes below are suggestions.

**Start with the disappearing accusation.** Guide the grey car out. Watch the trucker drop his pointing hand, check the opening and take it. Then try the same move with a box still in the turn. He should point lower. That difference sells the whole system.

## Eight findings

I opened every linked source below. For papers I read abstracts, for long manuals and talks the relevant sections. Confidence describes the evidence. Applying it to this junction is my inference.

1. **A pause can preserve purpose.** In [Chasing vs. stalking](https://pubmed.ncbi.nlm.nih.gov/21639674/), people steered a shape away from a pursuer. Extended bursts of random motion made pursuit hard to spot. Pauses did far less damage. High confidence for the experiment, moderate for traffic. A waiting truck can look purposeful if its driver keeps watching the gap. Random creeping risks hiding the goal.
2. **Proximity can give the wrong answer.** The [SUMO traffic simulator source, lines 575–653](https://raw.githubusercontent.com/eclipse-sumo/sumo/main/tools/traci/_vehicle.py) distinguishes a leader from neighbours blocking a lane change. It even warns that one model can return the whole group. High confidence in that distinction. If the game only knows a group is in the way, naming one car invents certainty.
3. **Recognition can be rewarding.** In [Grant and Gino’s experiments](https://pubmed.ncbi.nlm.nih.gov/20515249/), a brief written thank-you increased further helping through a sense of being valued. High confidence for human helpers. Moderate at best for game characters. Aim the thanks at the person who helped and let them see the result.
4. **Who gets a turn matters.** [Hades patch notes](https://www.supergiantgames.com/blog/hades-updates/) document changing event priorities so stories could progress. [Valve’s Left 4 Dead slides, pp. 78–82](https://steamcdn-a.akamaihd.net/apps/valve/2009/ai_systems_of_l4d_mike_booth.pdf) describe easing pressure after a peak. In 2026 [Darktide’s pacing designer](https://forums.fatsharkgames.com/t/feature-highlight-prophet-of-decay-enemy-design/125644) described pairing a boss’s rest with a horde. High confidence in these production practices. My transfer is to let a gesture or a reply own a moment before ordinary chatter resumes.
5. **Fresh wording and fresh meaning are separate jobs.** [Inkle](https://www.inklestudios.com/ink/) uses ink in its games. Its [manual](https://raw.githubusercontent.com/inkle/ink/master/Documentation/WritingWithInk.md) shows nested alternatives and a shuffled list that falls silent when exhausted. [Ubisoft’s Ghostwriter](https://news.ubisoft.com/en-us/article/7Cm07zbBGy4Xml6WgYi25d/the-convergence-of-ai-and-creativity-presenting-ghostwriter) drafts lines for writers. High confidence. Neither example establishes that more variations will stop twenty drivers making the same observation.
6. **Memory helps when the present calls for it.** [Generative Agents, 2023](https://arxiv.org/abs/2304.03442) retrieved past experiences in a research town. Its authors report contributions to believability from observation, planning and reflection. Moderate transfer. This was a sandbox study, no proof of cheap offline traffic. Save the last useful thing this driver saw each guide do.
7. **A grammar can restrict what comes out.** [Geng and colleagues, 2023](https://arxiv.org/abs/2305.13971) constrained a language model to permitted structures, including rules built for each input. High confidence for format. A perfectly formed accusation can still be false. For this small world, build the allowed phrases directly from visible facts and skip model inference.
8. **Local models reached players under specific conditions.** [PUBG 42.1](https://www.pubg.com/en/news/10179) offered a limited Ally Duo beta requiring an RTX card and at least 8 GB of video memory. [Krafton’s technical interview](https://developer.nvidia.com/blog/how-krafton-built-pubg-ally-a-co-playable-character-powered-by-nvidia-ace/) describes a two-billion-parameter model, short and long memories, and fast actions separated from language reasoning. High confidence for that release. Those requirements cover the mode as a whole. They tell us little about twenty cars on this PC.

I could not read the GDC Vault context-aware dialogue page or the SUMO documentation page. I used the SUMO source directly. No finding depends on memory alone.

## Ten proposals

Scores are my estimates out of ten in the order **feels alive / ease of building / answers the request**. Higher is better. Cost estimates cover building the idea. Existing gestures and driving checks should be cheaper to reuse than new animation or steering.

### 1. The unfinished accusation — 10 / 7 / 10

**Scene.** “That grey car…” The car backs clear. The hand drops and the truck starts turning. With the box still there, the driver points down instead. “Mind that box.”

**Why.** Players can change one thing and watch the driver revise his belief.

**How.** Have the driving check report what stops the next actual move, including the space the truck’s rear wheels need, and let that same result control pointing and words. When it changes, cancel old and queued claims immediately, check the move again and go if safe.

**Medium.** A stuck steering decision can survive a speech fix. A clear path with no progress still counts as a fault.

### 2. The missing half of the sentence — 9 / 8 / 10

**Scene.** In fog, “Why are you standing in the road?” You crouch. “Now I can barely see you.” Climb into the camper before he looks and all he sees is the van.

**Why.** A follow-up that drops the shared details sounds like the same person continuing a thought.

**How.** Assemble a line from a motive, a visible action phrase, a place and an optional consequence that fits the weather, using short forms for pushy drivers. Remember what this driver already said to this player and allow a follow-up only after a meaningful change they witnessed.

**Small.** Rapid pose changes could make him narrate every move. Wait for a settled pose and use whole phrases such as “wearing that box” or “carrying that box”.

### 3. The thank-you gap — 10 / 7 / 10

**Scene.** One player backs the white car away while the other guides the truck through. The trucker nods to the guide, then leaves room for the first player to cross. “You too. Go on.” A proud driver simply holds the gap and looks away.

**Why.** Returning a favour costs the driver a little time. The players can actually use the reward.

**How.** Credit witnessed signals that led to movement and the opening the driver used, keeping the two helpers distinct. Let a few drivers repay it once at a safe crossing opportunity, ending the offer if nobody crosses or the gap closes.

**Medium.** A polite pause can resemble another jam. Show the invitation first and never wave someone into moving traffic.

### 4. The vanishing landmark — 9 / 7 / 9

**Scene.** Approaching the knot in fog, “Where’s the petrol station gone?” Stopped beside the white car, “I can see his lights. That’s about it.” On the way out, “There’s the sign.”

**Why.** People notice weather through a change in what they can do or see.

**How.** Compare a familiar landmark or visible lights against distance, obstructions and current fog from the cab, remembering the last clear sighting. Speak on losing or recovering a useful view and suppress weather claims if a passing truck explains the loss.

**Medium.** A distance estimate may disagree with the picture. Use only landmarks players can verify.

### 5. Two hands, two orders — 9 / 8 / 8

**Scene.** One player waves the truck forward and the other waves it back. The driver looks between them and holds both palms up. One lowers a hand. The driver nods to the remaining guide.

**Why.** Asking for agreement reveals what the driver understood.

**How.** Match each visible signal to its intended vehicle and keep it only while current. On conflict hold safely, glance between the guides and return to normal driving when the conflict clears or both leave.

**Small.** A signal for the next car could stop the queue. Require clear targeting.

### 6. The witness behind the wheel — 9 / 7 / 8

**Scene.** The phone driver looks up at a whistle. A box is lying in front of him. “Whose is that?” The driver opposite saw the throw and turns towards the thrower.

**Why.** Two different accounts of one event let players infer who was paying attention.

**How.** Record the thrower only for nearby drivers looking at the release with a clear view. A sound can turn a head for the next event, while collision checks remain active throughout.

**Medium.** A missed glance may look unfair. If uncertain, react only to the object.

### 7. The borrowed sightline — 9 / 5 / 7

**Scene.** The truck hides the side road. The careful driver leans forward, inches to a better view and stops when a creature crosses. With the truck gone she sees across immediately.

**Why.** Moving to discover something makes uncertainty visible without a line of text.

**How.** When the view is blocked, compare the view from the cab with one safe stopping point still short of crossing traffic. Allow a single approach if it improves the view and the existing driving checks permit it.

**Large.** A bad stopping point can worsen the knot. Fall back to a lean if there is no safe gain.

### 8. The honk that dies out — 8 / 8 / 8

**Scene.** A pushy driver starts a racket. The front car moves, then the second. Each driver drops the complaint as the opening reaches them. The last driver is still craning to see why everyone else moved.

**Why.** A staggered response suggests separate viewpoints. Instant agreement suggests one mind.

**How.** Let each car react to its own leader’s progress, even while it must still wait. A local coordinator suppresses repeat complaints during the wave and releases speech if progress stalls again.

**Small.** Tiny rocking movements could silence everyone. Count useful gained space only.

### 9. The second whistle — 9 / 8 / 8

**Scene.** You whistle, then guide a driver out of a tight spot. At the next pinch the same driver hears you, lowers his phone and looks for your hand. A newcomer keeps looking ahead.

**Why.** Recognition is easiest to see beside someone who lacks the memory.

**How.** Save the successful sequence for that driver and guide until they leave the area. When a whistle draws attention, check for the familiar visible guide before favouring their gesture, with no automatic permission to move.

**Small.** Identifying a person by sound alone feels supernatural. Wait for visual confirmation.

### 10. The complaint changes hands — 9 / 7 / 9

**Scene.** “Move that white car!” Its driver points behind him. “Back into what?” The player removes the box at his bumper. He reverses and the first driver gives a sheepish nod.

**Why.** A reply reveals a second problem and gives players a way to settle the argument.

**How.** Pass a complaint to its visible target and ask whether the requested move really has a different blocker. Give that driver one reply ahead of idle talk, then end the exchange on a change of facts or after the reply.

**Medium.** Chains of accusations could become noise. Allow one exchange per unchanged problem and keep other solutions valid.

## My three

1. **The unfinished accusation** fixes the most damaging contradiction. Judge it with the bubbles hidden as well.
2. **The missing half of the sentence** gives the requested live wording and weather with a reason to stop talking.
3. **The thank-you gap** lets both players feel the reward, even from a driver too proud to say thanks.

**One request I would trim.** I would give the game lots of possible bubbles but avoid lots of bubbles on screen together. If five drivers complain about fog in five different ways, players still hear the same complaint five times.

**Offline plan.** Let the machine running traffic choose one current reaction per local exchange. Send both players the same speaker, target, phrase choices and cancellation with a sequence number so an old message cannot bring back a cleared accusation. Keep separate exchanges possible when players are far apart. Reuse driving facts and check extra views only on relevant changes. No service, model download or per-player fee.

**First comparison, proposed only.** Replay the same knot with the grey car gone, with a box left in the turn, then with a different grey car nearby. Watch both views for movement, dropped gestures, old lines returning and credit going to the wrong player. Repeat with the full queue and compare frame times over the same stretch. Ask players what the truck was waiting for and who helped it. A correct guess from movement alone is the strongest result.
