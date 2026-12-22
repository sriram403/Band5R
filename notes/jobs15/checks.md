# The Last Lamp, local g22

Built by GPT-6.3 Astra Dec 21. Finished Dec 22 by Claude Opus 5.6 after the
Codex limit (user continued the thread there).

## Checks (appdata/tunnel15, headless, normal speed, 1920x1080 for the walk)

- c3_tunnel: tunnel, lamp_rules, lamp_save in one game. 0 failures.
- c3_flee: lamp_flee, 18 flare spots, least 4.7 m in 1.5 s. Lightning 0.00.
- c3_road: lamp_approach (drive in from the bridge side), estuary_rules. 0 failures.
- planted_flash: flee and flash bugs put back, both fail as they should.
- planted_tunnel_*: all eight Dec 21 plants run one per game, each caught
  by its own check.
- take2: stopped by the 540 s runner limit under load, no failed checks.
- take3: the full two-player walk, lamp15. 0 failures, 174.7 game s.
  Review copy appdata/videos/tunnel15/tunnel15.mp4, 172 s, menu trimmed,
  frames sampled every 7 s. Flare 1:22, gate up 1:25, van through 1:50.

## Limits

- One scripted route on simulated keyboard and pad. No fresh player yet.
- Saves are applied in the same running game, not after a restart.
- No online run, no full game, no walk through to the mast puzzle itself.
- Sounds, muted play and frame rate not judged by ear or measured.
- The final flee and lightning edits had no independent review.
