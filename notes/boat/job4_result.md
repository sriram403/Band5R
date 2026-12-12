# Job 4b — The upturned boat

[Watch the puzzle](../../appdata/videos/boat11_puzzle_only.mp4) · [Full take](../../appdata/videos/boat11.mp4) · [Slipway close-up](../../FindingNaresh/_shots/job4_boatyard_ramp.png)

Video file `D:/mine/Agentics/T3_Code_Works/FindingNaresh/boat/appdata/videos/boat11_puzzle_only.mp4`

106.52 seconds of video at 1600 × 900, 25 fps, with AAC audio. One fresh take, no joins. The first 175 frames (7 seconds) were removed. Frame 174 still had the menu and frame 175 showed the boat. All 2,663 remaining frames were kept. The full file decoded successfully and audio measured −23.7 dB mean. I did not listen to the thunder separately.

## Where to look

Times are whole-second viewing cues in the puzzle-only video.

| Time | Beat |
| --- | --- |
| 00:00 | Boat 12, blue drum and perched gulls |
| 00:06 | P1 reads the crate note |
| 00:08 | P2 unties the bow |
| 00:14 | Wet sand cleared |
| 00:18 | Pry beam wedged |
| 00:23 / 00:29 / 00:33 | Rollers tucked by P1, P2 and P1 |
| 00:38 / 00:40 | “Pffft! Salty!” and “Oh! THAT way! Right!” |
| 00:43 | Brace for the wave |
| 00:46 / 00:54 / 01:02 | Three successful heaves |
| 01:03 | Drum free, gulls flying on P2’s side |
| 01:08–01:15 | P1 lifts the drum clear of the beam, puts it down on open sand and calls Naresh to follow |
| 01:16 | First G push |
| 01:19–01:23 | Drum climbs the slipway straight onto the promenade |
| 01:24–01:30 | Second G push down the inland apron to the van |
| 01:34–01:39 | P1 holds E at the cap, fuel rises and the tank message appears |
| 01:41 | Storm and “My friend says we should go north.” |
| 01:42–01:46 | Lightning brightens the road and the Five Roses sink on P2’s side |

## Verification

- Fresh trial [game log](../../appdata/playtest/FindingNaresh/live/points/boat11_20261212_115427_10624/game.log) — DONE in 107 s. Fresh recording [game log](../../appdata/playtest/FindingNaresh/live/points/boat11_20261212_115647_1372/game.log) — DONE in 104 game seconds. Both passed all seven steps with no script errors. [Recording client](../../appdata/videos/boat11.parts/part1.client.log) recorded 1,541 inputs and zero dropped. [Join report](../../appdata/videos/boat11.parts/joins.json) confirms one part.
- Split screen with P1 keyboard and P2 pad. Only setup is p2_pad. F1 → Puzzles → The upturned boat, then player inputs. The two log calls only read positions and hits. No game or physics changes.
- Two rolls from the original position fell 6.4 m short. P1 now carries the drum about 5.8 m on the sand before rolling. Recorded positions (x, z) were (1900.26, 584.92), (1867.71, 585.02), (1837.25, 592.95). The drum rolled smoothly over both ramps, with zero bowl hits and a final horizontal gap of 0.91 m to the cap. Naresh follows so both players can hear him.
- I inspected the [opening](../../appdata/videos/opening_final.jpg), [cut](../../appdata/videos/cut_final.jpg), all four three-second grids [1](../../appdata/videos/boat11_grid_1.jpg), [2](../../appdata/videos/boat11_grid_2.jpg), [3](../../appdata/videos/boat11_grid_3.jpg), [4](../../appdata/videos/boat11_grid_4.jpg), [half-second ramp views](../../appdata/videos/ramp_detail.jpg), [storm](../../appdata/videos/storm_final.jpg) and [subtitle](../../appdata/videos/north.jpg).
- Visibility limits — the hull partly hides the splash and the flying gulls are small. The dialogue is readable. Each final run logged one 0.1 m roller warning during placement. The [recording snapshot](../../appdata/playtest/FindingNaresh/live/points/boat11_20261212_115647_1372/snag_2_1_a.png) shows the roller tucked, no blocking contact was reported, and all three placements passed. No drum snag. Godot reported resource cleanup warnings at exit after DONE.
- The earlier take without the north subtitle is preserved in `appdata/videos/first_take/`. No commits, merges or pushes.
