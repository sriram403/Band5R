# Salt pans, local g22

One plan. Bring both players to the windbreak, match van and sail, collect
the rider where the rails break, reach the bridge road. Leave a free route
without it. No approach reset on the drive up from the harbour.

## Manifest at 1x

| Check | Plant | Failure required |
| --- | --- | --- |
| salt_rules | salt_short | Beam ends before 165 m |
| salt_rules | salt_chase | No bridge objective during pursuit |
| salt_duty | salt_phone | A phone press rolls the cart |

salt_rules uses a fixed gap, tarp, stopped exposure, chase, boil and a
test jug applied to the real radiator action. These are staged rule checks.
salt_duty gives the second job to Naresh, interrupts it, restores orders,
swaps to P1, coasts and pushes, then writes a moving journal to a test
slot. salt_reload checks the fresh world, braking and a safe exit.

salt13 jump and two-person setup 235029_18172 passed six steps and
2858 inputs, zero dropped. Looked at both views before the ride.
wind13 continues from the same menu route. coast13 starts at Fish truck
and carries fuel forward. No teleport between harbour and pans.

Clean salt_rules passed including staged repair. With salt_short and
salt_chase exactly those two assertions failed. Clean salt_duty passed
including the journal, phone and exit. With salt_phone only the phone
assertion failed. Fresh data profiles per launch. The headless run
uses ordinary physics time, no fixed FPS or speedup.

Salt_recovery reversed from a staged 13 m overshoot and recovered P2
under cover, 9.1 s. The heap sheltered the pickup even before the cart
opened. Salt_heaps checked the inside and outside of the beam edge and
crossed unseen with five stops in 117 s. This is the existing predictive
test driver, so it proves feasibility, not how easy a human will find it.

Dec 13 wind13_20261213_235346_17296 had zero exposure over the 170.6 m
rail run, then an immediate dash triggered pursuit. The bridge objective
advanced, but the van boiled near -1285. Failed the longer drive. See
stuck_8_van.png. The new driver waits for the current beam to point south.
Dec 13 coast13_20261213_235522_8672 guide walked into the moved truck.
Retake via the cleared lane. Original takes retained.

## Dec 19 evidence

- wind13_20261219_141152_18580. Nine steps DONE, 8843 inputs, zero
  dropped. 94.2 s. Rail hidden at stop and zero exposed ticks within
  range. No sighting, no boil. All three seated at end_f4.
- coast13_20261219_141152_19156. Fourteen steps DONE, 12930 inputs,
  zero dropped. 143.56 s. Left the harbour with 25.6 L after moving
  the truck, drove the next 226 m to the cart with 24.5 L, all aboard.
- Separate runs, ordinary game speed. In the first the driver helper
  uses cart distance and speed, the departure uses current beam heading.
  These are simulated inputs. Timing by a person still needs review.
- salt_auto at 1x, 6.7 s. Staged last nine metres, automatic pause,
  immediate override, then resume, dismount and follow. Companion tests
  use command calls. No complete solo or online walk.
- Both private 1080p runs wrote DONE and complete part1 footage. The
  temporary shell invocation stopped with a syntax error after part
  registration. Finished the same join_check.py join with absolute paths.
  Final files appdata/videos/crossing13/wind13.mp4 and
  appdata/videos_b/crossing13/coast13.mp4. Reviewed sampled frames from
  both routes. Short review is seconds 23-92 of wind13. Both run logs
  retain the wrapper failure. Game settings restored. No full suite.
