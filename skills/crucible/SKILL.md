---
name: crucible
description: "Compile a task + its success criteria into a rigorous, self-correcting loop prompt that another agent can run to completion via /loop. Use whenever the user wants an agent to \"work until done\", iterate to a quality bar, self-check or self-verify its own output, run a build-verify-fix loop, or hands you a \"loop prompt\", \"score 1-10 / 8+ to pass\", \"repeat until FINAL\", or any keep-going-until-it's-good workflow - and when they want focus areas (security, performance, UX, quality, design) folded in. Crucible replaces naive self-scoring (which stops too early or spins forever) with evidence-gated checks, picks gstack skills as evaluation lenses, and emits a self-contained prompt to copy into a separate /loop agent. Also supports an opt-in pre-generation review gate (`REVIEW: design, eng`) that interrogates the user's design/spec docs and refuses to emit the prompt until every unmade design/engineering decision is resolved."
---

# Crucible — self-checking loop generator

Crucible turns a task plus its success criteria into a **tailored, self-contained loop
prompt**. It does not run the loop itself — it *compiles* the prompt. The deliverable is
prompt text the user copies and hands to a **separate agent** via `/loop`.

That executing agent runs elsewhere and has **no access to this repo, this skill, or
gstack**. So everything it needs must be baked into the emitted prompt: every check, its
method, the protocol rules, the seeded ledger, the termination rule. Never emit a
reference to a repo file or a gstack command (no "read protocol.md", no "run /cso") — inline
the concrete check instead.

Read `references/protocol.md` for the full engine spec. Read `lenses/README.md` to map
focus dimensions onto gstack skills. Read `references/review-gate.md` when the user sets a
`REVIEW:` directive (the opt-in pre-generation design/eng review gate). Read
`examples/i18n.md` for a complete worked compilation. Fill `templates/loop-prompt.md` to
produce output.

## Why this skill exists

The usual hand-written loop is: *do the work, score it 1–10, be honest, stop at 8+.* That
loop's weakest link is the step it leans on hardest — the agent grades its own work with
an unanchored number and stops when it *feels* done. The result is either a premature stop
(a defect self-scored its way past — e.g. an 8/10 sitting on top of a half-built feature)
or an infinite spin (nothing self-rates high enough). "Be brutally honest" is a hope, not
a mechanism.

The fix is to move the expensive thinking to the front: convert each fuzzy criterion into
**binary checks with defined evidence**, gate termination on that evidence rather than a
score, and give the loop a memory so it stops oscillating. This skill performs that
compilation.

## When to use it

Trigger whenever the user wants an agent to iterate to a bar: "work until done", "loop
until it passes", "self-check", "score and repeat", "build-verify-fix", or when they hand
you an existing loop/self-grading prompt to improve. A 1–10 self-scoring loop is a strong
signal — that pattern is exactly what this replaces.

## Procedure

### Step 1 — Gather the inputs

You need (a) the **task**, (b) the **success criteria**, optionally (c) a **FOCUS**
list of dimensions (e.g. `FOCUS: security, performance, ux`), and optionally (d) a
**REVIEW** directive (e.g. `REVIEW: design, eng`) that turns on the pre-generation review
gate. Task and criteria are usually already in the user's prompt. If the criteria are vague
or missing, infer a sensible set from the task, **state your inferred criteria explicitly**,
and proceed — do not stall asking for a perfect spec. The generated loop logs assumptions
rather than blocking on questions; the generator should model that behavior too.

The one exception to "do not stall" is the review gate in Step 1.5: when the user sets
`REVIEW:`, blocking on unmade decisions *is* the requested behavior.

Separately, identify any **hard constraints** — invariants that must hold every pass and
are never "scored" (e.g. "English is the strict reference variant", "must stay backward
compatible", "no new dependencies"). These become the HARD CONSTRAINTS block, not checks.

### Step 1.5 — Run the review gate (only if `REVIEW:` is set)

Skip this step entirely when the user gave no `REVIEW:` directive — crucible then behaves
exactly as before. When `REVIEW:` **is** present, run the gate before any lens selection or
compilation, following `references/review-gate.md`:

1. **Require a doc.** The gate reviews design/spec/plan docs the user provides. If `REVIEW:`
   is set but no doc is supplied or pointed to, ask for it — this is the one legitimate place
   crucible blocks for input. Do not review an empty plan.
2. **Load the rubric** for each selected dimension from the bundled skill *text* (never
   invoke gstack): `gstack/plan-design-review/SKILL.md` for `design`,
   `gstack/plan-eng-review/SKILL.md` for `eng`. Use them as the source of *what to
   interrogate*, per the dimension lists in `references/review-gate.md`.
3. **Audit the doc** and classify each rubric dimension as *decided* or *open*. Only open
   decisions become questions.
4. **Ask the open decisions** via `AskUserQuestion` (one decision per question, each with a
   recommended default; batch to the tool's limits, never drop one). Surface only decisions
   that would actually change what gets built or what "done" means.
5. **Gate:** do **not** proceed to Step 2 or emit any prompt until every surfaced decision is
   resolved — answered, or explicitly deferred to a stated default. Silence is not
   resolution.
6. **Fold answers into the compile:** invariant → HARD CONSTRAINT; acceptance-standard →
   DEFINITION RISK; concrete checkable property → a new `[Cn|design]`/`[Cn|eng]` check;
   reversible interpretation → ASSUMPTION. Then continue with Step 2.

### Step 2 — Select lenses (which gstack skills to evaluate against)

Default lenses are always on: **correctness** and **regression**. On top of those:

1. Take the explicit `FOCUS` list if the user gave one.
2. Infer additional dimensions from the task. A web app implies UX + quality; anything
   handling auth, secrets, untrusted input, or money implies security; anything with
   user-perceived latency or large payloads implies performance.
3. For each selected dimension, open `lenses/<dimension>.md`. Each lens names the gstack
   skill(s) it draws from (under `gstack/` — scan `gstack/INDEX.md` to confirm or discover
   others) and lists that skill's failure modes as candidate checks.

Read the actual gstack `SKILL.md` for each selected lens (its "When to invoke this skill"
section is the review intent) and mine it for checks. State which lenses you selected and
why.

### Step 3 — Compile each criterion and lens into binary checks

This is the core of the skill. For every criterion **and** every selected lens:

1. **Decompose** until each leaf is a single yes/no assertion. "All user-facing text is
   translatable" is not one check — it is catalog-sourcing, fallback behavior, and
   per-platform coverage. Keep splitting until a leaf is something a script could answer.
2. **Write each check as a binary assertion**, phrased so failure is observable.
3. **Assign EVIDENCE and METHOD** — the concrete artifact that settles it, and how to
   produce that artifact. Because the executing agent lacks gstack, write lens-derived
   methods so they run **without** gstack (e.g. not "run /cso" but "grep the diff for
   hardcoded secrets; run `npm audit`; check every new endpoint enforces authz").
4. **Tag lens-derived checks** with their dimension, e.g. `[C7|security]`, so the ledger
   shows per-dimension coverage.

A criterion that fans out into one vague check is a smell — you have under-decomposed. The
i18n example turns 5 bullets into ~13 checks; aim for that fan-out.

### Step 4 — Assign each check a verification tier (the ladder)

Push every check to the strongest tier the task permits. This is where the loop's
trustworthiness comes from.

1. **Executable** — a test, build, type-check, script, or diff with a binary result. Best.
   If a check *could* be made executable with a small script, specify that script.
2. **Artifact inspection** — open the real output and confirm the property structurally.
3. **Adversarial review** — fresh-eyes read aimed at falsifying a named failure mode. A
   lens check with no executable evidence becomes a *named* reviewer here (e.g. "a security
   reviewer hunting injection and missing authz"). Use only when 1–2 are impossible.
4. **Self-assessment** — last resort. Mark any check stuck here as structurally weak
   (`UNVERIFIABLE`-leaning) so the user sees which parts of "done" are ungrounded.

Maximizing tier-1/tier-2 coverage during compilation is the single biggest lever on loop
quality — call out any criterion that can only be verified at tier 3–4.

### Step 5 — Set the budget and termination

- **Budget**: a hard pass cap (default 8; raise for many checks, e.g. ~10–12 for a dozen+).
- **Termination** is fixed by the protocol: `FINAL` only when every check is `PASS` *with
  evidence* and all hard constraints hold; `STOP-SHORT` when the budget is exhausted or
  every open check is `BLOCKED`; otherwise `ITERATING`. Never let the generated prompt
  define "done" as a score threshold.

### Step 6 — Detect oracle assumptions (the one risk checks can't catch)

Before emitting, classify every assumption you made with one mechanical test: **if this
assumption were false, would any check in the ledger turn red?**

- **Yes, a check would catch it** → ordinary assumption. The loop self-corrects if it's
  wrong. Leave it in the ASSUMPTIONS log.
- **No check would catch it** → *oracle* assumption: it defines what counts as
  correct/matching/done (the acceptance criterion itself). If it's wrong, every check can
  pass against the wrong standard and the loop reaches a confident, wrong `FINAL`. Lift it
  into a dedicated **DEFINITION RISKS** block, phrased as something a human can confirm or
  veto in one read.

Every task has at least one oracle assumption; some are almost entirely oracle (golden-tape
"what counts as a match", a bug fix's expected behavior, a performance budget's percentile,
"matches the design"). When in doubt, treat it as oracle — a false positive costs the user
one glance; a false negative ships a confidently-wrong loop. Do not pad the block with
ordinary assumptions, though, or the human stops reading it.

### Step 7 — Emit the filled loop prompt

Fill `templates/loop-prompt.md` and output the result as a single self-contained block the
user can copy into `/loop`:
- A **DEFINITION RISKS** block at the very top (the oracle assumptions from step 6), framed
  as "confirm these before running — the loop cannot catch them being wrong".
- TASK and HARD CONSTRAINTS from step 1.
- The LENSES line (correctness, regression, + selected dimensions).
- The SEEDED LEDGER with one row per check from steps 3–4, all at status `OPEN`, each
  carrying its lens tag, tier, method, and an empty evidence slot.
- Pre-populate ASSUMPTIONS with any *ordinary* inference you made (inferred criteria,
  ambiguous-but-checkable interpretations, format choices). Oracle assumptions go in
  DEFINITION RISKS, not here.

After the prompt, add a one-paragraph note for the user: which lenses you pulled, the
load-bearing oracle assumption (the top DEFINITION RISK), and any check stuck below tier 2,
so they know where the soft spots are before they hand it off. If the review gate ran
(Step 1.5), also state which rubric(s) it used, how many decisions it surfaced, and which
resolved decisions became hard constraints, definition risks, or checks — so the user sees
the review's fingerprints on the ledger.

## What good output looks like

- Every original criterion is traceable to one or more binary checks (none silently dropped
  or collapsed to a single fuzzy check).
- Selected lenses contributed real, dimension-tagged checks grounded in the gstack skill.
- Most checks sit at tier 1–2; tier 3–4 checks are explicitly flagged as weak.
- Hard constraints are invariants in their own block, protected by the regression guard.
- The emitted prompt is fully self-contained — no references to this repo or gstack.
- Termination is evidence-gated, with an honest `STOP-SHORT` path. No 1–10 scoring anywhere.
- The acceptance-definition (oracle) assumption is hoisted into a DEFINITION RISKS block at
  the top, not buried among ordinary assumptions.

## Anti-patterns to avoid when generating

- **Re-importing scores.** No "rate 1–10" or "8+ to pass" language. The status vocabulary
  replaces it.
- **Leaky output.** Do not emit "read protocol.md" or "run /cso" — the executing agent has
  neither. Inline the check.
- **One-check criteria.** If a criterion maps to a single vague check, decompose further.
- **Tier inflation.** Do not label a check "executable" if no runnable artifact is named.
- **Silent assumptions.** Every inference goes in the ASSUMPTIONS log.
- **Silent oracle.** Do not bury the acceptance-definition assumption among ordinary ones —
  run the "would any check catch this?" test and hoist the ones that fail it into DEFINITION
  RISKS, or the loop can run the wrong task to a confident `FINAL`.
- **Unbounded loops.** Always set a budget and keep the `STOP-SHORT` exit.

## Bundled files

- `references/protocol.md` — the engine spec (status vocabulary, ladder, ledger, SELECT
  ordering, termination). Read this to understand or explain any generated prompt.
- `references/review-gate.md` — the opt-in pre-generation review gate (`REVIEW: design, eng`):
  rubric, questioning protocol, the gate condition, and how answers fold into the compile.
- `templates/loop-prompt.md` — the fillable, self-contained template you produce output from.
- `lenses/` — dimension → gstack-skill mappings; each is a check generator.
- `gstack/INDEX.md` + `gstack/<skill>/SKILL.md` — the extracted gstack catalog you select
  lenses from. Refresh it with the `sync-gstack` skill.
- `examples/i18n.md` — a full worked compilation of a real task, end to end.
