# v8: the cross-audit brief (2026-12-01)

Two blind implementation specs were written from `notes/v8/brief.md` (read it first):
`notes/v8/spec_claude.md` (Claude Opus 5.5) and `notes/v8/spec_gpt.md` (GPT-6.2 Astra). You audit THE OTHER model's
spec (named in your task), reading the code in `D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev` (branch `v8`) to check
its claims. You write no code, run no game, edit no file except your audit.

The user's usage is scarce: ONE build + ONE check round. The referee will merge the two specs by applying your exact
changes, so be concrete and short.

## Write (under ~80 lines)

1. **Wrong claims:** each claim that the code contradicts (file:line, what the code really does).
2. **Keep / change / cut:** for each numbered section of the spec, one line: KEEP, CHANGE (the exact new text), or CUT
   (why: what it costs vs what it saves). Prefer the simpler of the two specs where both are safe.
3. **Missing:** anything the brief asks that this spec doesn't answer, or a risk it misses (a clock the dial would
   touch, a resume / gate break, a check that can't fail, a plant no scenario reaches).
4. **Its planted-control table:** which rows can't fail as written, which are redundant, the minimal set that still
   proves each piece.
5. **Cost:** is its check-round estimate believable? Give yours in game minutes.

Output: `D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev\notes\v8\audit_<you>_of_<them>.md`. Reply with one line: the
path and the 3 changes that matter most.
