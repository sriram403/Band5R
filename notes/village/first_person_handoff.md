FIRST: Read all six SKILLS files in full before any project reads, edits or child jobs. Announce the list first, then confirm what you actually read. Use bounded chunks through the last line, including any truncated sections. Carry on immediately.

TASK: Lead the approved #12 first build in Finding Naresh. Extend the EXISTING first-person Naresh gym. Gates 1 and 2 approved. The goal is giving real Naresh an ordered job during simultaneous local split-screen play.

SKILLS:
- C:/Users/srira/.agents/skills/project-memory/SKILL.md
- C:/Users/srira/.agents/skills/game-dev/SKILL.md
- C:/Users/srira/.agents/skills/testing-and-verification/SKILL.md
- C:/Users/srira/.agents/skills/first-principles-solving/SKILL.md
- C:/Users/srira/.agents/skills/me/SKILL.md
- C:/Users/srira/.agents/skills/two-model-research/SKILL.md

READ NEXT in order:
- D:/mine/Agentics/T3_Code_Works/FindingNaresh/main/notes/handoff_village.md (live status)
- D:/mine/Agentics/T3_Code_Works/FindingNaresh/main/AGENTS.md
- D:/mine/Agentics/T3_Code_Works/FindingNaresh/main/CLAUDE.md
- D:/mine/Agentics/T3_Code_Works/FindingNaresh/main/notes/MASTER_PROMPT.md (current rules, game and architecture)
- D:/mine/Agentics/T3_Code_Works/FindingNaresh/main/notes/TODO.md (Right now)
- D:/mine/Agentics/T3_Code_Works/FindingNaresh/main/design/NARESH.md
- D:/mine/Agentics/T3_Code_Works/FindingNaresh/main/design/PUZZLE_CHANGES.md (section 12 including all Gate 2 picks)
- D:/mine/Agentics/T3_Code_Works/FindingNaresh/main/notes/TEST_MILESTONE_E.md (E1 real gym)
- D:/mine/Agentics/T3_Code_Works/FindingNaresh/main/notes/TESTING_METHOD.md (current method)
- D:/mine/Agentics/T3_Code_Works/FindingNaresh/main/notes/ROUGH_NOTES.md (recent mistakes including rejected prototype)
- D:/mine/Agentics/T3_Code_Works/FindingNaresh/main/notes/LESSONS.md (relevant gym and command lessons)

DONE: #11 complete. Existing gym already has both players, Naresh, lever, shutter, crank and box. The rejected overhead demo on g21 and its 38 checks prove nothing about this feature. Rebuild has not started at handover.

SCOPE: Start from current main containing this brief. Preserve D:/mine/Agentics/T3_Code_Works/FindingNaresh/dev and g21 untouched. Use a clean separate D: project development copy for gameplay, suggested sibling commands on g22 if free. Local split-screen only. Preserve main gameplay, existing online support and all unrelated work. No standalone scene, replacement avatars, overhead cameras, replacement movement, new launcher or mock command simulation. Use the game's Play.bat and F1 > Gyms > naresh. No crane, village production build or online work yet.

NOW:
1. Before delegating, inspect these existing files and trace a command from input to Naresh:
- D:/mine/Agentics/T3_Code_Works/FindingNaresh/main/FindingNaresh/scripts/world/GymBuilder.gd (_naresh_gym)
- D:/mine/Agentics/T3_Code_Works/FindingNaresh/main/FindingNaresh/scripts/dev/DevMenu.gd (Gyms)
- D:/mine/Agentics/T3_Code_Works/FindingNaresh/main/FindingNaresh/scripts/core/Boot.gd (player and Naresh spawn)
- D:/mine/Agentics/T3_Code_Works/FindingNaresh/main/FindingNaresh/scripts/player/PlayerRig.gd
- D:/mine/Agentics/T3_Code_Works/FindingNaresh/main/FindingNaresh/scripts/ui/CommandWheel.gd
- D:/mine/Agentics/T3_Code_Works/FindingNaresh/main/FindingNaresh/scripts/ui/PlayerHUD.gd
- D:/mine/Agentics/T3_Code_Works/FindingNaresh/main/FindingNaresh/scripts/naresh/Naresh.gd
- D:/mine/Agentics/T3_Code_Works/FindingNaresh/main/FindingNaresh/scripts/dev/PlayTest.gd (t_naresh)
2. Launch the actual game (D:/mine/Agentics/T3_Code_Works/FindingNaresh/main/Play.bat is the player entry point). Use the project's hidden, muted equivalent. Inspect both first-person views and a V / D-pad Up command in the existing gym. Capture baseline images. Verify input, movement and actor behaviour before splitting jobs.
3. Build in small steps. First prove one queued command in the real gym and visually compare with baseline before expanding. Then shared editable 12-step list, single editor and transfer, manual discovery, delayed launch, saved targets and retargeting, pause, obstruction, insert correction, resume without replay, local solo switching and preservation of progress. Demonstrate two busy players with Naresh doing a parallel job. Use real gym mechanisms. Compare manual and delegated routes including first-time setup. Keep agreed scope and record gaps honestly.
4. Focused checks, affected area and smoke, real inputs, watched walkthrough, inspect both views and fresh video. Verify real game identity before test counts. Keep changes in ledger. Record parked issues for polish. No full run.

STOP: Present the tested first-person command playground with exact clickable development Play.bat, menu steps, controls, inspected video and timestamps. Wait for player review before crane, merging or publishing gameplay. If blocked, explain the actual blocker after trying safe alternatives. Never end with an unstarted promise.

KEY RULES: Use GPT 6.3 Astra Medium Standard, no Claude or switches. Check roster before model selection. Fresh small GPT jobs and independent review per project rules. Every agent including reviewers gets this full structured format tailored to its job, with FIRST and SKILLS directly in the launch message, exact paths, acceptance criteria and stopping point. Review the original goal first. Watch runs behind windows muted, all project data on D:. Report every half hour. Automatically push only project notes after checking outgoing commits. No gameplay pushes, merges or deletes without user approval.
