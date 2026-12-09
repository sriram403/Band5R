# Puzzle #9 ("The Five Roses") — Gemini 4 Neon (high) vs Claude Opus 5.5 (high) A/B Scorecard (2026-12-09)

## Gemini 4 Neon (high) Build Summary
- **Worktree / branch:** `D:\mine\Agentics\T3_Code_Works\FindingNaresh\roses_neon` (`g18-neon`, fresh from `main` `4e8cbf7`)
- **Commits:** `fec934d` (Step 1), `8fb969f` (Step 2) — not pushed, not merged
- **Active build time (Steps 1 + 2):** **40 min total** (Step 1: 22 min `19:32:03 -> 19:54:18 IST`, Step 2: 18 min `19:56:08 -> 20:13:42 IST`)
- **Code footprint (`git diff --stat main..HEAD -- FindingNaresh/scripts`):** **16 scripts**, **+2,157 / -287 lines** (23 files total incl. 3 procedural WAVs + `.import` + `tools/gen/roses_sounds.py`)
- **Compile:** 0 SCRIPT ERRORs
- **Solo watched checks:**
  - `roses,evidence,bessi_jumps`: **50/50 PASS** (`roses` 94.5–101.1 fps, `evidence` 103.0 fps, `bessi_jumps` 96.3 fps)
  - `photo8_world,photo8_mech,shutter,boat`: **28/28 PASS** (0 failures, 0 regressions)
- **Status:** Stopped cleanly after Step 2 awaiting user choice before Jobs 3–4 (planted-bug proofs + watched walk & recorded video).
