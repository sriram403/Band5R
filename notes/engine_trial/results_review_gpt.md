# G1 results review · Godot 4.7 and Unreal 5.8

**Supported with caveats. Prefer Godot for the tested puzzle workflow.** Both yards demonstrated the five gameplay cases. Godot reached a recorded gate pass sooner and replayed a saved change about 6.7 times faster. The report overstates how precisely the decision rule was frozen.

| Report row | Call | Evidence |
|---|---|---|
| C1a · hide behind cover | KEEP | Three starts per engine reached both covers and the goal with zero P1 sight ticks. Removing the wait tripped `c1a.unseen` in both case proofs. |
| C1b · chase | KEEP | All three angles ended in catches. Sending the keeper straight stalled it in the chase in both proofs. UE reached 0.00 m clearance at 50°. |
| C2 · moved box | KEEP | Both moved-box runs show a path through A before the move, then a physical crossing through B. Leaving the box off the nav map stalled P1. The plans and video grids agree. |
| C3 · reload holding the map | KEEP | J5 compared each reload with its fresh reference. Five paused samples per engine held position. Both map-on shots show the overlay on P2’s half. Dropping the holder failed at load. UE has stills only for this case. |
| C4 · split views and controls | KEEP | Both passed distinct simultaneous moves and TAB routing. UE’s viewport receives device IDs before the engine assigns players. The J5 plant moved P2 by 3.70 m on P1’s W key. Godot injects raw events. Physical devices remain untested. |
| C5 · held gate and edit | KEEP outcome, DOUBT reported clock | Both passed C5 and the C2 regression. The editors independently wrote different C5 judges. I applied each version’s four rules to both engines’ saved runs. Both clean takes passed both versions. Both plants failed on missing plate activation or arrival. |
| Co-op basics | KEEP measured runs, DOUBT “behind the whole time” | Both ran two instances. Solo medians were 0.73 and 6.54 ms under different loads and rendering settings. UE used TSR without Lumen or virtual shadows. Actual internal resolution was unknown. Its focus logs sampled UE in front before focus returned. A 50 ms sampler cannot establish a 1 ms duration. |
| Build cost | KEEP as observed | Godot used 10 min setup + ~27 build, UE 29 + 64 including its interrupted builder. Both had 120 build minutes. Godot built second and read UE’s findings. These are costs for this sequence. |

**Fairness.** Both used the corrected yard table. The shared watcher fix (743c768) preserved genuine stalls for either engine. J5 added a failing fixture for an empty frozen hold and reran both C3s. Its viewport fixtures and UE rerun support the C4 ruling. The edit briefs allowed 30 minutes each, used fresh builders with matched settings, and recorded zero help. Both branches descend from the corrected handover at 2411aba. Separate instructions and independent implementations support the seal. The shared filesystem leaves actual reads unaudited.

**Decision.** Section 5 stops the edit clock at the recorded pass. The take verdicts and first warm saves bound that finish at **7:12–7:26 Godot and 10:57–11:13 UE** from receipt. Even the closest endpoints clear 25% of the slower time. The reported 27.6% (10.5 vs 14.5 min) includes warm runs and paperwork. Warm medians independently differ by 85% (5.3 vs 35.8 s). Both tuning locations avoided compilation, a Godot script constant and a UE launch-time ini value. Godot’s middle sample passed the delay check and failed focus. One edit per engine leaves builder variation open. A second unseen edit with fresh builders is the named deciding test.

- **MUST** Use the recorded-pass endpoint for the decision and label the longer figures as whole-job time.
- **MUST** Qualify “frozen M5.” The pre-edit spec retained 25% and removed the five-minute floor. The larger-value denominator and explicit warm tolerance first appear in J5’s report, after both clocks were available.
- **SHOULD** Distinguish UE’s observed focus return under the J1 ruling from the original zero-foreground requirement. Link J5’s UE C4 verdict pair because the case-level proof file still says NOT PROVED from J1.
- **NIT** Give the two Godot retries as observed foreground changes. The focus log alone cannot identify an intentional click.
