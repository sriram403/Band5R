# Online co-op: parked for later

The user, 2026-12-05: for now online co-op only has to work safely between two PCs in different places, both on good
Wi-Fi. Everything below is for a future build, not now.

## Goal now
- Two PCs apart, good Wi-Fi at both ends (about 100 ms round trip or less): playable, nothing breaks.
- Connection through Steam friend invites, using the free Spacewar test ID 480 (GodotSteam). The game isn't released,
  so no store fees.

## Parked: menu start (2026-12-19)
- Over the internet use Steam (built 2026-12-19, `scripts/net/SteamLink.gd`); by address needs the host's router to let port 24565 through.
- A host whose port is already taken (another game hosting) only says "could not open the connection" in the corner.
- The lobby has no ready check, chat or kick; the joiner can't rejoin after the host leaves without going back to the menu.
- Choosing Controller with no controller plugged in falls back to controller slot 0 silently.

## Parked: bad connections
- Tune the smoothing for high lag (200 ms and more: far-away friends, bad Wi-Fi).
- Handle lost or out-of-order messages (only tested on one PC so far).
- A warning on screen when the lag is too high.
- Let the player with the better internet host (host choice, or a hint about who should host).
- (Done 2026-12-05: P2's PC now runs the van itself while P2 drives.)
- The host's update message is slightly over the size limit for one packet (1444 vs 1392 bytes): fine on one PC, check on real Wi-Fi.

## Parked: small faults seen in the first test (2026-12-05)
- (Fixed 2026-12-19: P2's PC tells the host its controls on joining; P2's hints show E on a keyboard, X on a pad.)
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

## Parked: Steam (2026-12-19)
- First real two-PC run: notes/ONLINE_STEAM_TEST.md (joining is untested until then).
- Steam's own overlay invite window doesn't open (the game isn't started by Steam): removed 2026-12-19; the in-game
  list (every friend, with in the game / online / offline) sends the invite instead.
- Address play is kept only as launch flags (`--net=host`, `--net=join=<ip>`) for tests on one PC; the menu is Steam only.
- A friend's "Join game" from the Steam friends list only reaches the game while it is on Play online or later
  (Steam starts there); before that Steam would try to start Spacewar itself.
- Mac / Linux add-on files were left out (Windows only for now).

## Where the code is
- Merged into `main` (2026-12-10). Menu start: branch `pc/2026-12-19-online-menu` (title menu > Play online:
  Host / Join / Address / Controls -> the lobby -> Start; Leave to main menu; only the clicked window plays; Alt frees the mouse).
- `FindingNaresh/scripts/net/NetCoop.gd`: `_make_peer()` is the only place that knows the connection type. Steam
  replaces just that.
