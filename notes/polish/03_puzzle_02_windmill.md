# Final polish, part 2, puzzle 1: the windmill (first on the road; the file name has the old number)

PAUSED Dec 23 by the user, no picks given. Bring it up when they reach the windmill.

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
