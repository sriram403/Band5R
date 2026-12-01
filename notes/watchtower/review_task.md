# Task: review the build plan for puzzle #7, the coast watchtower (GPT reviewer)

You are the REVIEWER. Read-only: you run no game, write no game code, no test code and no plan of your own. You
write ONE review file. (The project's rule: Claude plans and builds, GPT reviews; `CLAUDE.md` / `AGENTS.md`.)

Skills to load by name first: game-dev, testing-and-verification, first-principles-solving.
Do not read the skills library folder by path.

## Read (absolute paths)
1. The plan: `D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev\notes\watchtower\spec.md` (branch `g16`).
2. The agreed design it must follow: `D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev\design\PUZZLE_CHANGES.md`,
   section "## 7. The coast watchtower" to the end (later rounds win over earlier ones).
3. Whatever game code the plan names, to check its claims (`D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev\FindingNaresh\scripts\...`),
   and `D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev\notes\TESTING_METHOD.md` sections v7 and v8.

## What to check
1. **Does it follow the agreed design?** Anything missing, anything added that nobody agreed.
2. **Do the numbers work together?** E.g. the keeper's time out of sight of the ramp vs the climb time (a margin),
   hiding-spot spacing vs its sight range, the pin's 50 m on the paper map at split-screen size, hearing ranges vs
   distances. Recompute; say where a number is a guess dressed as a fact.
3. **Claims about the existing code:** spot-check at least 8 (file + line), say true / false.
4. **The tests:** does each rule have a check that can fail? Any check that would pass on a broken game? Any part of
   the walk at 2x that should be 1x (or the reverse)?
5. **Cost (important):** the plan says ~25 builder hours, the user was told 4-6. For every layer and for the ~62
   planted bugs: keep / simplify / cut, each with the real miss it guards against and the hours it saves. Give one
   leaner version that keeps every rule the user agreed proven (name its hours), and say what it gives up.
6. The plan's open questions Q1-Q5: agree or disagree with each pick, with the reason.

## Write `D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev\notes\watchtower\review_gpt.md`
Numbered findings, each: MUST / SHOULD / NIT, the spec section, the problem, the exact change (text the main thread
can apply), and the miss it guards against. Then the cost table (keep / simplify / cut, hours) and the lean version.
Strict: every claim with evidence (file:line, a sum) or marked "I think". "Looks good" is not a review.
Do not commit, do not edit any other file. Budget: about 30 minutes.

## Report (your last message, short)
The review's path, the count of MUST / SHOULD / NIT, the top 3 findings in one line each, and the lean version's hours.
