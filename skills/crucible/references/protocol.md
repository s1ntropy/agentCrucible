# The Crucible Protocol (engine spec)

This is the generic engine. It is task-agnostic. The `SKILL.md` generator reads this
file to produce a *tailored* loop prompt for a specific task; an executing agent can also
read this file directly to understand why the generated prompt is shaped the way it is.

---

## The core principle

A self-checking loop is only as good as its verification step. Everything else is
plumbing. The dominant failure mode of naive loops is that the **agent grades its own
work with an unanchored score and stops when it *feels* done** — which is exactly the
moment a second opinion is most valuable.

Two consequences follow, and the whole protocol exists to prevent them:

- **Premature stop** — a defect escapes because self-assessment passed it.
- **Infinite spin** — no criterion ever self-rates high enough, so the loop never ends.

The cure is the same for both: spend effort *once*, up front, converting fuzzy success
criteria into concrete checks with defined evidence, then gate termination on
**evidence**, not opinion. Front-loading the expensive thinking is what makes the loop
efficient — you stop re-litigating "is this good?" on every pass.

---

## Phase 0 — COMPILE (run once, before the loop)

Do not enter the loop until this is done. Compilation is pre-registration: you commit to
what "done" means *before* you can be tempted to move the goalposts.

For the task as a whole:

1. **Restate the task and the hard constraints** in one or two sentences. Hard
   constraints are non-negotiable invariants (e.g. "English is the strict reference
   variant"). They are not criteria to score — they are properties every iteration must
   preserve.
2. **Select lenses.** Default coverage is correctness + regression. If the task (or an
   explicit `FOCUS` list) implicates a dimension — security, performance, UX, quality,
   design — pull in that lens's checks too. A lens is a *source of checks*, not a separate
   agent: it contributes candidate binary checks that join the same ledger. (In this repo,
   lenses map to gstack skills under `gstack/`; see `lenses/README.md`.)
3. **Set an iteration budget** — a hard cap on passes (default 8). The loop must
   terminate at FINAL or STOP-SHORT before exhausting it.

For each success criterion (and each selected lens):

4. **Decompose it into checks.** A check is one *binary* assertion. A criterion like "all
   user-facing text supports translation" is not a check — it is several
   (catalog-sourced strings, locale fallback, per-platform coverage, …). Split until each
   leaf is something you could imagine a script answering yes/no.
5. **For each check, declare its EVIDENCE and METHOD.**
   - *Evidence*: the concrete artifact that would settle the assertion (a passing test, a
     scanner report showing zero hits, a schema field, a diff).
   - *Method*: how you will produce that evidence (run this test, grep this property,
     diff these key sets). When the method comes from a lens, state it concretely enough
     that an agent **without** the lens's tooling could still execute it.
6. **Assign each check the strongest feasible verification tier** (see ladder below). If
   the best available tier is self-assessment, mark it so now — it tells you which checks
   are structurally weak before you start.
7. **Flag oracle assumptions.** Run one mechanical test on every assumption you made: *if
   this were false, would any check in the ledger turn red?* If the answer is **no**, the
   assumption defines the **oracle** — what counts as correct/matching/done — and no
   evidence the loop can gather will catch it being wrong. Lift these out of the ordinary
   assumptions log into a dedicated **DEFINITION RISKS** block for human confirmation
   *before* the loop runs. (See "The oracle problem" below.)

The output of Phase 0 is the **seeded ledger** (see below), with every check listed at
status `OPEN`.

---

## The loop (repeat each pass)

### 1. SELECT — choose this pass's single target, by priority

Do not blindly attack the weakest criterion; that causes thrashing. Use this order:

1. **Regressions first.** Any check that was `PASS` and is now not. A regression always
   jumps the queue — you broke something that worked.
2. **Newly-unblockable `BLOCKED` items.** A check was blocked; the blocker is now gone.
3. **Highest-leverage `OPEN`/`PARTIAL`/`FAIL` check.** Leverage = cheapest path to `PASS`,
   or the check that unblocks the most others. Ties broken by hard-constraint risk.

State the chosen target and one sentence of why.

### 2. WORK — change the actual artifact

Produce or modify the real thing: the file, the test, the config, the schema. Not a
description of the change. If the task has no runnable artifact, the work product is still
a concrete output (a document, a spec) that the CHECK step can inspect.

### 3. CHECK — verify, adversarially

- Run the target check's METHOD. Frame the check as an attempt to **falsify** the
  assertion, not confirm it. Ask "what input makes this fail?" before "does this pass?"
- **Run the regression guard:** re-verify every check currently at `PASS`, using its
  recorded METHOD. Cheap re-checks are the price of not oscillating.
- Re-confirm every **hard constraint** still holds.
- Assign each touched check a status from the vocabulary and **attach the evidence**. A
  status without evidence is not a status.

### 4. UPDATE LEDGER

Write the new statuses. Append to:
- the **assumptions log** — any decision made in lieu of asking (with the assumption made explicit),
- the **tried-and-failed log** — approaches that didn't work, so you don't retry them,
- the **regression set** — currently-broken-but-was-passing checks.

### 5. DECIDE

- **All checks `PASS` with evidence attached, and all hard constraints hold → print
  `FINAL`** and emit the final ledger. Stop.
- **Budget exhausted, OR every remaining open check is `BLOCKED` → print `STOP-SHORT`.**
  Emit the ledger, list each blocked/failing check with what would unblock it, and state
  plainly that the task is not complete. Honest non-completion beats a fake `FINAL`.
- **Otherwise → print `ITERATING`** and go again at SELECT.

---

## Status vocabulary (replaces 1–10 scores)

Numeric self-scores invent precision the agent does not have and let it pick the number
that ends the loop. Use these instead:

| Status | Meaning |
|---|---|
| `OPEN` | Not yet worked or verified. |
| `PASS` | Assertion holds; evidence attached. |
| `FAIL` | Assertion checked; does not hold. |
| `PARTIAL` | Holds for some cases, fails others; the failing cases are listed. |
| `BLOCKED` | Cannot proceed without something unavailable (missing dependency, ambiguous spec, external system). The unblocking condition is recorded. |
| `UNVERIFIABLE` | No evidence stronger than the agent's own opinion is available. This is *not* a pass — it is an explicit flag that the check is ungrounded. |

Only `PASS` (with evidence) counts toward termination. `UNVERIFIABLE` never silently
becomes `PASS`; if a criterion can only ever be `UNVERIFIABLE`, that is a finding to
surface, not to launder.

An optional confidence tag (`low`/`med`/`high`) may be added to a `PASS` when the evidence
is real but indirect. Skip it when the evidence is a clean executable result — the result
*is* the confidence.

---

## Verification ladder (always prefer the highest feasible tier)

Self-assessment is the floor, never the default. For each check, climb to the strongest
tier the task actually permits.

1. **Executable check** — a test, build, type-check, script, or diff that runs and yields
   a binary result. Strongest because it does not depend on the agent's judgment.
2. **Artifact inspection** — open the real output and confirm the property structurally:
   grep that every catalog key exists in every locale; read the schema field; count the
   rows. Judgment is involved but anchored to a concrete artifact.
3. **Adversarial review** — a fresh-eyes read whose *explicit* goal is to break the work,
   hunting a named failure mode. Use when nothing executable or structural exists. To get
   real value, the reviewer must drop the "I just made this" prior — restate the
   assertion from scratch and try to defeat it. Lens-derived checks that lack executable
   evidence land here as *named* reviewers (e.g. "a security reviewer hunting injection").
4. **Self-assessment** — last resort. Any check that bottoms out here is recorded as
   `UNVERIFIABLE`-leaning and flagged as a weak point in the final ledger.

A good Phase 0 pushes as many checks as possible up to tiers 1–2, because that is where
the loop's trustworthiness comes from.

---

## The oracle problem (the one thing the ladder cannot catch)

The verification ladder makes a check *trustworthy*, but a check only ever verifies the
property you told it to. If that property is itself wrong, every tier — including a clean
executable result — passes against the wrong standard. A golden-tape comparator that
byte-matches the wrong acceptance semantics is green and wrong. A regression test that
encodes the wrong expected behavior is green and wrong. This is the failure the rest of
the protocol cannot detect, because the evidence is real — it just answers the wrong
question.

So assumptions split into two kinds, handled differently:

- **Ordinary assumption** (scope, approach, format). If wrong, some check fails and the
  loop iterates. It is *self-correcting* — that is what the loop is for. Keep it in the
  ASSUMPTIONS log.
- **Oracle assumption** (what counts as correct/matching/done — the acceptance criterion
  itself). If wrong, *no* check fails; the loop reaches a confident, wrong `FINAL`. It is
  *not* self-correcting. Surface it as a **DEFINITION RISK** for a human to confirm before
  the loop starts.

**The detector is mechanical.** For each assumption, ask: *if this were false, would any
check in the ledger turn red?* "No check catches it" is the signature of an oracle
assumption. Every task has at least one; some — golden tapes, bug-fix expected behavior,
performance budgets/percentiles, "matches the design" — are almost entirely oracle, so the
DEFINITION RISKS block is where their real risk lives.

The loop does **not** re-verify DEFINITION RISKS each pass (it cannot — that is the whole
point). They are confirmed once, up front, by the human. Getting one wrong does not produce
a red check; it produces a correct-looking run of the wrong task.

---

## The ledger (carried across passes; this is the loop's memory)

Maintain and reprint a compact ledger every pass. Without it the loop oscillates — fix A,
break B, fix B, break A — with no record.

```
TASK: <one line>
HARD CONSTRAINTS: <invariants that must hold every pass>
LENSES: <correctness, regression, + any FOCUS dimensions>
BUDGET: pass <n> of <max>
DEFINITION RISKS (human-confirmed before run; the loop cannot catch these): <oracle assumptions>

CHECKS
  [C1] <assertion>                  status: PASS (high)   tier: executable   evidence: <ref>
  [C2] <assertion>                  status: PARTIAL       tier: inspection   evidence: <ref> | failing: <cases>
  [C3] <assertion>                  status: BLOCKED       tier: —            unblock: <what is needed>
  ...

REGRESSIONS THIS PASS: <none | [Cx] was PASS, now FAIL because …>
ASSUMPTIONS: <running list>
TRIED-AND-FAILED: <running list of dead ends>
```

A check sourced from a lens carries its lens tag, e.g. `[C7|security]`, so the ledger
shows per-dimension coverage at a glance.

---

## Anti-patterns this protocol is designed to prevent

- **Self-graded escape** — stopping because a self-assigned 8 felt like enough. Killed by:
  evidence-gated termination.
- **Goalpost drift** — quietly redefining a criterion mid-loop to make it pass. Killed by:
  Phase 0 pre-registration of checks.
- **Oscillation** — fixing one criterion while silently breaking another. Killed by: the
  regression guard + carried ledger.
- **Weakest-first thrashing** — burning passes on a hard criterion while cheap wins and
  blockers sit. Killed by: leverage-based SELECT ordering.
- **Infinite spin** — never reaching all-pass, never stopping. Killed by: the budget +
  `STOP-SHORT` honest exit.
- **False precision** — debating 6 vs 7 on a signal that is really pass/partial/fail.
  Killed by: the status vocabulary.
- **Silent oracle** — burying the acceptance-definition assumption in the general log, where
  it looks as cheap to get wrong as a format choice, so the loop runs the wrong task to a
  confident `FINAL`. Killed by: the "would any check catch this?" detector + the
  DEFINITION RISKS block confirmed before the loop starts.
