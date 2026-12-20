# Online co-op through Steam: the two-PC test sheet

Built 2026-12-19 (branch `pc/2026-12-19-online-menu`). Steam carries the game between the two PCs: no addresses, no
router settings. Free: Valve's test app Spacewar (480) and the GodotSteam add-on (`FindingNaresh/addons/godotsteam`).

## Before the test (once)

- [ ] **Two Steam accounts**, one per PC (a second free account is fine).
- [ ] **Friends:** send the friend request FROM the main account (a new account that never bought anything can't
      send requests, only accept them); accept it on the second account.
- [ ] **PC 2 gets the game:** clone `https://github.com/sriram403/Band5R`, switch to branch
      `pc/2026-12-19-online-menu`, and put `Godot_v4.7.1-stable_win64.exe` and
      `Godot_v4.7.1-stable_win64_console.exe` in `tools/godot/` (README "Setup after cloning").
- [ ] **Both PCs:** Steam open and signed in, then double-click `Play.bat` (the first start takes a little longer).

## The test

PC 1 = host (Player 1), PC 2 = joiner (Player 2). Tick each one; write a note when something looks wrong.

1. [ ] Both: **Play online**. The menu says "Steam: signed in as <your name>". (Steam shows you playing "Spacewar".)
2. [ ] Both: set **Controls** (one keyboard + mouse, one controller is a good first try). Play online shows only
        Host, Join, Controls, Back.
3. [ ] PC 1: **Host**. The lobby shows your name and "Waiting for Player 2 to join...".
4. [ ] PC 2: **Join**. PC 1's name is listed as "Join <name>". Pick it.
5. [ ] Both lobbies show both names; PC 2 says "Connected. Waiting for the host to start."
6. [ ] PC 1: **Start the game**. Both start together.
7. [ ] Walk together, look around, both see each other move smoothly.
8. [ ] Both into the van; P1 drives a lap. Then swap: P2 drives.
9. [ ] Prompts on each PC show that PC's buttons (E on a keyboard, X on a controller).
10. [ ] Note the **ping** at the bottom of the screen: ______ ms. Any jumps or freezes? ______
11. [ ] PC 2: ESC > **Leave to main menu**. PC 1 goes back to the lobby ("Player 2 left the game").
12. [ ] PC 1 again: **Invite a friend** > pick PC 2's name. PC 2 gets the invite in Steam chat; accept it while
        the game is open on Play online: it joins the lobby straight away.
13. [ ] Pull PC 2's Wi-Fi for 10 s during play: what happens on each PC? ______
14. [ ] PC 1: ESC > **Leave to main menu**: PC 2 goes back to its lobby ("The host left the game"), then Leave.

## If something fails

- "Steam isn't running": open Steam, sign in, open Play online again.
- PC 2's list is empty: PC 1 must be in its lobby (Host) and the two accounts must be friends; it appears by itself.
- Send the logs: the folders `appdata/FindingNaresh/logs/` and `appdata/FindingNaresh/net/` from both PCs (or just
  tell Claude the time it happened).

## Already checked on one PC (2026-12-19)

Host made a real Steam lobby and hosted on it; the lobby page showed the Steam name; Invite opened (no
friends online then); Leave went back to the title. Joining needs the second account, so steps 4-14 are new.

## Rejoin and invite check manifest (2026-12-20)

From the repo in Git Bash run `tools/run_game.sh --headless --audio-driver Dummy --script ../tools/check_online.gd`.
Both rows must print PASS and the process must exit 0. Append `-- --method-fixture=<name>` to break one row at a time.

- rejoin (`stale_rejoin`) drops queued throttle and accepts step 1 and the first button press after disconnect.
- invite (`invite_interrupt`) ignores invites outside Play online and Join a friend. Both pages still allow joining.

On two PCs after step 12, start again and immediately walk and interact on PC 2. Also back out of Play online,
start an offline game and accept a Steam invite. The offline game must stay open. Return to Play online to join.
