# Final polish, part 2, puzzle 1: the windmill (first on the road; the file name has the old number)

## Fresh proposal, 2027-01-02, after design/FUN.md. **Picked 2027-01-02: A, 1 A (may cross the road), 2 A (wake up beside it)**
Not started: the traffic is finished first (the user). First in a test place of its own, only the puzzle and what belongs to it, no world round it (the user). Brief: design/ROUND_TRAFFIC_2027-01-02.md, "walk".
Everything here is Claude's suggestion. Replaces the December proposal below, which stays for its list of small faults.

**What is wrong today against FUN.md:** one holds a button for 45 s and only watches, the other does the same butt four times.
Once it is done nobody would do it again. The good part: the head-butt, the tall tower, the fall, the view from the top.

### A. Take the windmill for a walk (the boldest, my pick)
The storm has walked the windmill off its stones and into the meadow. Its cable no longer reaches the switch house.
- **One at the lever:** the fan is the engine. More wind in it = the tower shakes, feet lift, longer steps. Too much = it runs away.
- **The other at the legs:** a butt on a lifted foot swings it the way you face. So the windmill is steered, step by step, like
  walking a heavy fridge across a kitchen. The lever player sees the lean, the leg player sees the feet: they have to shout.
- **Any way that works counts:** walk it to its stones, walk it only as near as the cable reaches, pull the cable to it, pull a leg
  with the van on the rope, or leave it and get the gate open by hand or by ramming.
- **Silly:** it tramples the fence, puts a foot through a shed roof, steps over the van, chases a player. It can fall; it is
  winched up by its own fan again, never the end.
- **Ride it:** one can stand on the walkway at the top while the other walks it.
- **Answers at once:** ground shakes, snow drops off the trees, birds leave, drivers stop and get out to look.
  **Later:** deep footprints stay across the meadow, and a driver further on tells of a windmill that crossed the road.
- **Is it real?** A tall stiff thing walks when it is rocked from side to side; heavy statues have been moved upright that way
  with ropes. A windmill doing it by its own fan is a joke on that, not a fact.

### B. The stuck leg (the December pick)
One butts the opposite leg out on purpose, so the stuck foot lifts, the other butts it home. Smaller, a cleverer "aha", but once
it is understood there is no reason to do it again.

### C. Leave the puzzle, repair only the ten small faults (list below)

### How it would go
1. A as a toy on the Try list: bare meadow, tower, lever, four legs, the van, a fence to trample. Fun or out.
2. Only then into the world, with the cable, the gate, the ladder, the view and the napin as they are today.
3. First thing to prove, before any joke: does steering it by butts feel good, and can two people really get it to a place they
   chose? If the toy does not do that, B.
Also first: P2's shove failed in the last December run, cause unknown (below).

### Questions for the user
1. A walk it (my pick), B stuck leg, C only repairs.
2. May it cross the road and stop the cars? A yes (my pick), B it stays in the meadow.
3. When it falls on somebody: A they wake up beside it with a dent in the snow in their shape (my pick), B start again as today.

## Older: paused Dec 23 by the user, no picks given

Same way as puzzle 1 (02_puzzle_01_water_works.md): play, propose, wait for the
picks and the time limit, build, test, video. Nothing in the game changed yet.

## Proposal, Dec 23 2026, awaiting the user's answers

One scripted walk was watched (tools/play_walk.sh puzzle2 --fresh, pictures in
appdata/tmp/wm/now_1 to now_3.jpg, not in git). It covers the mistake, the fix,
the climb, the napin and the map. Texts read in the code. Not tried: letting go
of the lever half way, a leg slipping twice, solo TAB, online, how it sounds.

The run passed nine of its ten steps. The last failed: the van went through the
gate and off the road, but P2's shove (hold RB) did not throw P1 out, and the
game logged no push. Cause not traced: the game or the old script. Kept picture:
fail_10.png in appdata/playtest/FindingNaresh/live/points/puzzle2_20261223_134336_6272.
Trace it first in the build.

### What is missing

Solved the moment the note is read, then the same thing four times. The lever
player holds one button for 45 s. Butting a leg works from any side, so there is
nothing to work out.

### The idea (suggestion)

A butt pushes a leg the way you face. From outside: back in. From inside, under
the windmill: further out. A leg going out rocks the tower, and the opposite foot
lifts off its stone.

1. Early mistake: run in from underneath, butt the first leg, it goes OUT, the
   tower rocks and the opposite foot lifts and drops with a clank. First time it
   does not bring the windmill down.
2. Two legs as today, from outside.
3. The last leg is stuck: the whole weight sits on it, butts only clonk.
4. The answer: one knocks the opposite leg out from inside on purpose, the stuck
   foot lifts, the other butts it home, then both knock the first one back. Both
   are needed, so the lever is let go and the fan runs down meanwhile (from 80 %
   to nothing in 18 s today).

World marks: a forehead dent on the INSIDE of each leg, scrape marks on the
stones, both random-looking. Every normal slide also lifts the opposite foot a
little, so a careful player sees it too.

- 10 / 10: the windmill has walked off its four stones. Two players rock it leg
  by leg, step by step, back on to them, with the fan turning.
- Pick: the stuck leg, as above.
- Smallest: only the small faults.

To solve in the build: solo TAB (the lifted foot waits during a switch), saves,
the F1 reset, never stuck for good, the windmill, windmill_fall and puzzle2 tests
which butt from any side.

Repeats: the way of teaching is the water works' (mistake, later on purpose), the
move is new. Both end in power and lamps, known and accepted since 2026-10-06.

### Small faults. S seen in the run, R read in the code

1. S. The lookout puzzle's white board (LookoutRelay, 1.9 m) covers the power
   dial, the sign and the door of the switch house. The dial is unreadable. The
   board must keep facing the lookout deck, so the dial moves to its own post by
   the lever.
2. S. The goal says "The ladder's down" about 5 s before the ladder falls.
3. R. Hold H and Naresh's note both give the whole answer.
4. S. The same two texts come at every leg, over the fan.
5. S. "You come to by the gate", but you wake at the lever, far from the gate.
6. S. The flattened player stands upright in the partner's view.
7. S. "What a view" shows while you face the gearbox wall, and the fan fills the
   front. Show it when they look out over the rail.
8. S. The map shows mouse buttons to the pad player. Shared by the whole game.
9. R. The creak plays every 1 to 2.6 s all the way up, the same sound family the
   user disliked at the pump. Three loud sounds together at every slip.
10. S. The lever's handle and its prompt sit in the middle of the holder's view.

### Look (suggestion)

White tower and fan, grey legs, black hub, stones and lever stand. Red only on
the lever and on the light of the leg that is sliding. A leg that is home shows
steady white, not green. Gate pole black and white. Chest white and black, the
napin's head red.

### Questions sent

1. The puzzle: A the stuck leg (pick), B the walking windmill, C small faults only.
2. Naresh's note: A "The legs walk. Use your head (G / RB)." (pick), B as it is.
3. The small faults: A all ten (pick), B name the ones to leave.
4. The look: A as above (pick), B change something.
5. How long to build.
