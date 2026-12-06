# Online co-op: parked for later

The user, 2026-12-05: for now online co-op only has to work safely between two PCs in different places, both on good
Wi-Fi. Everything below is for a future build, not now.

## Goal now
- Two PCs apart, good Wi-Fi at both ends (about 100 ms round trip or less): playable, nothing breaks.
- Connection through Steam friend invites, using the free Spacewar test ID 480 (GodotSteam). The game isn't released,
  so no store fees.

## Parked: bad connections
- Tune the smoothing for high lag (200 ms and more: far-away friends, bad Wi-Fi).
- Handle lost or out-of-order messages (only tested on one PC so far).
- A warning on screen when the lag is too high.
- Let the player with the better internet host (host choice, or a hint about who should host).
- (Done 2026-12-05: P2's PC now runs the van itself while P2 drives.)
- The host's update message is slightly over the size limit for one packet (1444 vs 1392 bytes): fine on one PC, check on real Wi-Fi.

## Parked: small faults seen in the first test (2026-12-05)
- P2's hints show controller buttons ("[X]") even on a keyboard ("[E]"): the hint text is worded on the host.
- P2's speedometer reads 0, the mirrors are blank, no sound on P2's PC.
- P2's HUD speed (km/h) and the fuel / heat / coolant bars don't update live while P2 rides as passenger: the
  host doesn't send them (seen in the live test, 2026-12-06). About 15 min to fix. The user first decides whether
  this HUD readout is needed at all.

## Parked: the rest of the game online (estimate 4-8 weeks)
- Send the state of every system to the joined PC: puzzles, carried items, the van's gauges and damage, Naresh,
  creatures, weather, story, the paper map and journal, sounds and effects.
- Only the host rolls random numbers (228 places in the code).
- Pause, menus and save / load in an online game.
- Getting in and out of the van through the doors online (the test seats players directly).
- Testing on two real PCs over the internet, and through Steam.

## Where the code is
- Branch `pc/2026-12-05-online-coop-test` (local, not pushed).
- `FindingNaresh/scripts/net/NetCoop.gd`: `_make_peer()` is the only place that knows the connection type. Steam
  replaces just that.
