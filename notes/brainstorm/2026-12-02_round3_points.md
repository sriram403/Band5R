# Brainstorm round 3 (2026-12-02 ~8 PM): the user's points, word for word, + the facts so far

Status: NOT yet discussed with GPT (brainstorm-together v2 §1b: Claude writes its take into a discussion file, a fresh
GPT child reviews it, then ONE answer to the user). The user moved this to a new thread.

## The user's points (verbatim, two messages)

**Message 1 (~7:50 PM):** "you know what, let's do the full test sweep why not, do the noisy gravel as well, but make
it complex to traverse through the area like make it harder on this puzzle, let's brainstorm, also are we using
pathfinding on both engines or only on ue5, and is it for both player bot and enemy bot, how is the testing currently
done"

(Answered in the old thread, facts: each yard uses its own engine's pathfinding; the player bot uses it in both and
turns it into real key / stick presses; the keeper's CHASE uses it in both; the keeper's ROUND is a fixed timed loop in
both; the real game still has NO pathfinding. Testing flow: script steps -> bot presses real inputs along the
engine's route -> the game logs every event + heartbeats -> a live watcher stops a stuck / off-plan run -> the judge
gives PASS / FAIL with the reason -> the same run with a planted bug must FAIL. Proposed the "gravel field": 10 / 10 =
gravel across the whole width, scattered silent stepping stones, crouch quiet (~4 m) / walk loud (~12 m), the keeper
walks to the noise and searches 5 s, P2 throws a pebble from above to draw it away, + dry leaves + a clattering plank.
Claude's pick: without leaves + plank; cap 45 min per engine.)

**Message 2 (~7:55 PM):** "1, A also let's make it actual gameply why not, they need to reterive from the house, so
once one player in, he have to retrieve a key to get out of the room and once he entered the keeper noticed some
movement inside the room so it quickly go into investigation mode and now it's actual AI behavious should be there,
where it would first round and check the building, then it would enter the building and do a sweep, then it climbs a
ladder and look from top so  the player should move slowly once the keeper entered, and they should cleverly navigate
the room (here i'm thinking we could let the Player bot do this on it's own so we should have player AI as well) and
once it does it final move of moving to the ladder and climbing that's the window to take the key and get out coz as
soon as we take the key the keeper should know where the player is coz an alarm, then the p1 rushing outside to p2 and
then both put the key inside a door and leave before the keeper catch them, basiccally what i'm trying to do is, how
can we use UE5 to it's power like what does that have compared to gadot which would make the time of building stuff
less matter but testing accuracy on our end goes higher like using behavious tree to navigate both Keeper and player
rather than us actually pressing the key simulation in code ( i think that's how we are doing ) or something i don't
know that UE5 really good at that would make us test and have fun more than gadot so the accuracy is higher,
basically i'm trying to see where the accuracy of building and testing would be lot higher than the build time
themself i know UE5 weight is much more than gadot, it's a advanced engine but it should have some advantages right ?
what do you think"

So: "1, A" = the gravel field at Claude's pick (field + stones + crouch + keeper walks to the noise + P2's pebble).
The cap question (30 vs 45 min) was not answered. Then "let's do this in a new thread actually".

## Claude's first notes (not yet checked by GPT; the new thread must verify each fact before using it)
- The user's model is right: today the bot's moves are simulated key / stick presses, decided by our own script.
  That is a strength for testing the player's real controls; a behaviour tree that moves the body directly would skip
  the controls. A middle way to weigh: an AI "brain" decides (where to hide, when to move), its "hands" still press
  real inputs.
- UE 5.8 ready-made pieces that may fit (verify in the installed source / docs): Behavior Trees + Blackboard, State
  Tree, AI Perception (sight + hearing via noise events), EQS (score candidate spots, e.g. "out of the keeper's
  view"), nav links / smart objects (ladders), nav areas with costs (the gravel), Gameplay Debugger (live AI overlay),
  Visual Logger + Rewind Debugger (record and scrub WHY an AI did something), Functional Tests / automation.
  Godot 4.7: navigation (regions, links, travel costs, avoidance) built in; behaviour trees only via add-ons; no
  perception, no EQS, no visual logger (all hand-written; the yard already hand-writes sight).
- A cost to weigh: most UE AI tools are editor ASSETS (binary), not text; an AI builder writes C++ / drives the editor
  to make them, which may be slower and more fragile than Godot's all-text scenes. The trial's edits were code-only.
- Test accuracy today comes from the engine-neutral judge, watcher and planted bugs, not from the engine. What UE may
  add is faster DIAGNOSIS (seeing why it failed) and a more believable keeper sooner. A way to measure it: a planted
  bug, and time how long a fresh AI takes to find the cause with each engine's tools.
- The user's heist is big (approach + hut + key + keeper investigation with a round, a building check, an indoor sweep,
  a ladder look + alarm + run + two-player door). Likely 2-3 builder h per engine, not 45 min; say the cost.
- Project rules that apply: hardest version first (10 / 10), both players on foot with a job (P2 outside: ideas =
  the pebble, watching through a window and calling, holding the exit door), no repeat of an earlier puzzle, the idea
  test before real use (§1c), Claude plans + GPT reviews + a fresh Claude builder.
