# Finding Naresh: what is open

Only open work, one line each. Done = delete the line (the ledger keeps what was done). Before 2026-12-31:
`notes/archive/TODO_until_2026-12-31.md`.

## Next: the journey on from P2's house, in road order (the user, 2027-01-01: "let's start cooking the rest")
What was left over from List 17 waits for the final polish: `notes/POLISH.md`, "Left from List 17".
1. **The mountain, rough version built** (design/FUN.md): they play, we keep what is fun. Still to build from that sheet: finds in
   the wood, the torch, the jam under the porch, the heavy chest into the van, truck manners on the road, trouble that follows Naresh.
   Which 3 or 4 of today's puzzles stay: asked, waits for the user.
2. The windmill: proposal ready since Dec 23 (notes/polish/03_puzzle_02_windmill.md). Waits for their pick.
3. The coolant: a new co-op puzzle in place of the old one (design/COOLANT_NEW.md, pick: the water lift). Waits for their pick.
4. Then the rest of the way in order, each one played, proposed, agreed, built: barn maze or lookout, the ghat, the watchtower,
   Bessi (photo, roses, shutter, boat), the village, the salt pans, the estuary bridge, the tunnel, the mast, home.

## Waiting for the user
- Unreal Engine 5: a talk, nothing built before it.
- The real racing wheel: set up and driven by them.

## Known faults, parked
- **From the log of their play on 2027-01-02:** the van left standing at the nails, 12 cars stood behind it for the rest of that game and found no way past. Job "queue" in design/ROUND_TRAFFIC_2027-01-02.md.
- Round of 2027-01-02, small: a hedge stands at the snow wall where nothing else should (`l12_waiting`); the goal line says "wave him back" while he waits for the van to be moved; the lift stands still after loading a save until the lever is pulled; P2 was thrown out of the tub when it was let go 2.4 m up; no typing on a controller, only phrases; saving with the tub on the hook not tried.
- A bathtub dragged by the rope slides on into a player when it is hooked to the van; a first fix broke hooking it again.
- Not run on the joined game: `m1_jump` STORY2, `l14_nails_busy`, `l14_nails`.
- **Frame rate with the denser wood not measured** (`lag`, `m1_wood:M1=FPS`, old against new, quiet PC). Before it: front yard 41 fps, the slowest place.
- The second jam with the Orchard does not come: it waits until nobody sees its place, and some of it stays in view (`r5_whole:R5_WITH=orchard`, 0 of 5, older than the faster tests).
- Idea, not measured: the made-up noises (engine, wind) worked out once and stored; they cost more than half of a tick in a profile.
- Thrown things do not fall into the gap between the front seats (opened and taken out again on 2027-01-01, commit f86d4701: a player must not fit in).
- A more important speech bubble does not cut in (`t1_bubble`); the arrogant driver does not cut in, honk, bump (`l8_consequence`); a full radiator still takes water (`l12_van`); a truck driver's head 0.17 rad off (`l8_looks`); third gear at half gas (`wheel_clutch`); `l14_nails`: "no two vehicles overlap".
- `l10_bump`, `l7_bin`: not looked at.
- Seldom no flat at all: both nail trucks go by with their load on (the van rammed first, then a car in between). Way round for now: F1, Skip to, Flat tyre.
- The truck that cuts in and brakes: does the scene still work on today's road? Its old tests were for the old road.
- The first 3 s of driving off have 30 to 40 ms frames.
- Map picture: the sea shows bands; smoke puffs are coarse close up. More: `notes/POLISH.md`.

## Later
- Everything after P2's house: puzzles in order, texts, flow. One full run of the whole game.
- Sound pass and music, settings (text speed), saving checked, the Windows .exe, final look agreed with the user.
- LAST OF ALL, when the whole game is finished (the user, 2026-12-30): online. Begun: branch `l16-online`.
