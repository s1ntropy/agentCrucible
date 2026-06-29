# Loop prompt template

This is the artifact crucible fills in and hands to the executing agent (via `/loop`). It
is **self-contained**: an agent given only a filled copy of this — with no access to
crucible, this repo, or gstack — can run the loop correctly. Replace every `<…>`, delete
this header block, and inline every check (never reference an external file or skill).

---

## DEFINITION RISKS — confirm before running (the loop cannot catch these being wrong)
These are the assumptions about *what counts as correct/matching/done*. No check below will
turn red if one of these is wrong — the loop would pass against the wrong standard and reach
a confident, wrong `FINAL`. Read them first; fix any that are wrong here, before running.
- <oracle assumption 1 — the acceptance criterion the whole check set hangs on>
- <…>

## TASK
<one-sentence statement of what to build/produce>

## HARD CONSTRAINTS (invariants — must hold after every pass, never "scored")
- <e.g. English is the strict reference variant: all keys originate in English; other locales are a subset; missing keys fall back to English>
- <…>

## LENSES APPLIED
correctness, regression<, + any FOCUS dimensions, e.g. security, ux>. Lens-derived checks
are tagged `[Cn|dimension]` below. (These were compiled in; you do not need any external
tool to run them — each carries a self-contained method.)

## OPERATING RULES
- Work in a loop. Each pass: SELECT one target, WORK, CHECK (adversarially), UPDATE the ledger, DECIDE.
- Verification uses evidence, not opinion. For each check use the strongest available tier:
  executable check > artifact inspection > adversarial review > self-assessment.
- A check is only `PASS` when its stated evidence is attached. Self-assessment alone is `UNVERIFIABLE`, never `PASS`.
- Status vocabulary (no 1–10 scores): `OPEN` `PASS` `FAIL` `PARTIAL` `BLOCKED` `UNVERIFIABLE`.
- SELECT order each pass: (1) regressions, (2) newly-unblockable BLOCKED items, (3) highest-leverage open check (cheapest path to PASS or unblocks the most others). Not "weakest first".
- Run the regression guard every pass: re-verify all current `PASS` checks. A `PASS → not-PASS` flip is a regression and takes priority next pass.
- Re-confirm every hard constraint holds every pass.
- Do not ask questions. Make a sensible assumption, log it in ASSUMPTIONS, and continue.
- Treat the DEFINITION RISKS above as confirmed and fixed; do not re-verify or relitigate them — they are the standard you are checking against, not something to check.
- Budget: <N> passes max. Terminate at FINAL or STOP-SHORT before exhausting it.

## TERMINATION
- All checks `PASS` with evidence AND all hard constraints hold → print `FINAL`, emit the final ledger, stop.
- Budget exhausted OR every open check is `BLOCKED` → print `STOP-SHORT`, emit the ledger, list each unmet check with its unblocking condition, state plainly it is incomplete.
- Otherwise → print `ITERATING`, continue.

## SEEDED LEDGER (start here; carry and reprint every pass)
```
TASK: <one line>
HARD CONSTRAINTS: <invariants>
LENSES: correctness, regression<, …>
DEFINITION RISKS (human-confirmed; not re-checked by the loop): <oracle assumptions>
BUDGET: pass 1 of <N>

CHECKS
  [C1]        <binary assertion>     status: OPEN   tier: <executable|inspection|review|self>   method: <self-contained how-to>   evidence: —
  [C2|security] <binary assertion>   status: OPEN   tier: <…>                                    method: <…>                       evidence: —
  [C3|ux]     <binary assertion>     status: OPEN   tier: <…>                                    method: <…>                       evidence: —
  ... (one row per check; criteria and lenses decomposed into binary checks)

REGRESSIONS THIS PASS: none
ASSUMPTIONS: <none yet | the load-bearing interpretation goes here>
TRIED-AND-FAILED: <none yet>
```

## OUTPUT FORMAT PER PASS
```
PASS <n>/<N>
SELECT: [Cx] — <why this target>
WORK: <what changed; reference the actual artifact>
CHECK: [Cx] <status> — <evidence>. Regression guard: <result>. Hard constraints: <hold/violated>.
LEDGER: <reprint updated ledger>
DECIDE: FINAL | STOP-SHORT | ITERATING
```

Begin at pass 1. Run until FINAL or STOP-SHORT.
