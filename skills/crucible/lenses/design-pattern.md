# Lens: design-pattern

**gstack source:** `gstack/review/SKILL.md` (pre-landing PR review — analyzes the diff for
SQL safety, LLM trust-boundary violations, conditional side effects, and other structural
issues) and `gstack/health/SKILL.md` (code quality dashboard — composite structural score).

Apply when the task adds or restructures non-trivial code — new modules, abstractions,
boundaries, or shared utilities — or whenever the user puts `design-pattern` / `architecture`
in FOCUS. This is the structural/maintainability lens, distinct from `quality-control`
(does it work?) — it asks *is it built well?*

## Candidate checks (decompose to the ones the task actually implicates)

| candidate assertion | method (self-contained, no gstack) | tier |
|---|---|---|
| New code reuses existing abstractions instead of duplicating them. | grep for near-duplicate logic; confirm the change extends/uses existing utilities | inspection / review |
| Module boundaries are respected: no layering violations or cyclic imports. | run a dependency/cycle checker (`madge --circular`, `import-linter`); assert none introduced | executable |
| Side effects are explicit and localized; no hidden mutation inside conditionals. | inspect changed functions for side effects buried in branches; confirm they're surfaced | review |
| Public interfaces are minimal and cohesive (no leaking internals, no god-object). | inspect the new API surface; assert each export has a single clear responsibility | review |
| Coupling is low: the change doesn't force edits across many unrelated modules. | inspect the diff's blast radius; assert changes are localized to the owning module | inspection |
| Naming and structure match surrounding conventions (reads like the existing code). | compare against neighboring files for idiom, naming, file organization | review |
| Error/return contracts are consistent with the codebase (same error type, same shape). | inspect new code's error handling vs the established pattern | inspection |
| No premature abstraction: indirection introduced only where there are ≥2 real callers. | inspect new abstractions for actual reuse; flag single-use indirection | review |

## When no executable evidence exists

Most design checks are tier 2–3 — structure is judged, not run, except cycle/dependency
analysis (push that to tier 1). Emit a named tier-3 reviewer: *"An engineer doing a
pre-landing structural review of the diff — hunting duplication, layering/boundary
violations, hidden side effects, leaky interfaces, and code that doesn't match house style.
Restate what good structure looks like here and judge against it; default to FAIL on an
unjustified abstraction or boundary break."*
