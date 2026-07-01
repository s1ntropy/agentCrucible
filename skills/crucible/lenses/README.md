# Lenses

A **lens** maps an evaluation dimension onto one or more gstack skills and turns that
skill's review intent into candidate crucible checks. Lenses are *check generators*, not
agents — they enrich the COMPILE step (Phase 0). They do not run alongside the loop, and
they impose no inter-agent coordination.

## How a lens is used

1. Crucible selects lenses in Step 2 (default `correctness` + `regression`, plus the
   `FOCUS` list and anything inferred from the task).
2. For each selected lens, crucible opens this file's mapping, then reads the actual gstack
   `SKILL.md` named below (its "When to invoke this skill" section is the review intent).
3. Crucible mines the lens's failure modes into binary checks, assigns each the strongest
   feasible verification tier, and tags it `[Cn|dimension]` in the ledger.

## Critical: the output must be self-contained

The emitted loop prompt runs in a **separate agent that does not have gstack**. So a lens
check's METHOD must be written to run *without* gstack. Use the gstack skill as the source
of *what to check*, but express *how to check it* in plain, portable terms:

- ✗ `method: run /cso`
- ✓ `method: grep the diff for hardcoded secrets/keys; run the project's dependency
  auditor (npm audit / pip-audit); confirm each new endpoint enforces authz`

If no executable or inspectable evidence exists for a lens check, it becomes a **named
adversarial reviewer** at ladder tier 3 in the emitted prompt (e.g. "a security reviewer
hunting injection and missing authz") — still self-contained, just weaker.

## Dimension → gstack source map

| Lens (dimension) | gstack skill(s) | what it evaluates |
|---|---|---|
| `security` | `cso` | secrets, dependency/supply-chain, OWASP Top 10, authz, injection, transport |
| `performance` | `benchmark` | load time, Core Web Vitals, bundle/resource size, regressions |
| `ux` | `design-review`, `ios-design-review` | visual consistency, spacing, hierarchy, states, "AI slop", slow interactions |
| `quality-control` | `qa`, `qa-only`, `health` | functional bugs, repro, edge cases, lint/type/test/dead-code health |
| `design-pattern` | `review`, `health` | structural review (trust boundaries, side effects), coupling/cohesion, duplication |

Other gstack skills in the catalog (`gstack/INDEX.md`) can be promoted to lenses ad hoc —
e.g. `devex-review` for a tooling task, `plan-eng-review` / `plan-ceo-review` for plan-time
scope review, `spec` to sharpen vague requirements before COMPILE. The five files here are
the defaults that cover the dimensions the user named most often.

**Lenses vs. the review gate.** A lens is a *check generator* that runs silently during
compilation. The **review gate** (`references/review-gate.md`, opt-in via `REVIEW: design,
eng`) is different: it runs *before* compilation, interrogates the user's docs against the
`plan-design-review` / `plan-eng-review` rubrics, and blocks generation until the user
resolves each unmade decision. Same gstack sources, different job — one emits checks, the
other gates on human answers.

## Files

- `security.md` — → gstack `cso`
- `performance.md` — → gstack `benchmark`
- `ux.md` — → gstack `design-review`, `ios-design-review`
- `quality-control.md` — → gstack `qa`, `qa-only`, `health`
- `design-pattern.md` — → gstack `review`, `health`
