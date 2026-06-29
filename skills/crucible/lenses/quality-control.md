# Lens: quality-control

**gstack source:** `gstack/qa/SKILL.md` and `gstack/qa-only/SKILL.md` (systematic web-app
QA — functional testing, repro steps, health score, screenshots) and `gstack/health/SKILL.md`
(code quality dashboard — wraps type checker, linter, test runner, dead-code detector,
shell linter into a composite score).

Apply to almost any build task; always on as part of the default `correctness` coverage,
and explicitly when the user puts `quality` / `quality-control` in FOCUS.

## Candidate checks (decompose to the ones the task actually implicates)

| candidate assertion | method (self-contained, no gstack) | tier |
|---|---|---|
| Type checker passes with no new errors. | run the project type checker (`tsc --noEmit` / `mypy` / etc.); assert 0 new errors | executable |
| Linter passes with no new violations. | run the linter (`eslint` / `ruff` / `golangci-lint`); assert clean on changed files | executable |
| Test suite passes; changed code has tests covering its branches. | run the test runner; assert green + new/changed logic has covering tests | executable |
| No dead code / unused exports introduced. | run a dead-code detector (`knip` / `ts-prune` / `vulture`); assert no new unused symbols | executable |
| Primary user flows work end-to-end without errors. | exercise each happy-path flow in the running app; assert completion with no console/server errors | inspection / executable |
| Edge cases are handled: empty input, max input, duplicate, concurrent, offline. | enumerate the edge cases for this feature; add a test per case; assert handled (no crash, sensible result) | executable |
| Error paths fail gracefully (clear message, no stack trace to user, no partial write). | trigger each failure mode; assert graceful handling + atomicity | inspection / executable |
| No regressions in adjacent features the change could touch. | run the existing suite for adjacent modules; manually exercise the riskiest neighbor | executable / inspection |

## Anchoring

This lens is the most executable of all — type/lint/test/dead-code are tier-1 by
construction. Push everything here to tier 1; only the flow-level and edge-case checks may
need tier-2 inspection, and even those should get tests where feasible. This lens is what
catches the ganu failure mode (an "8/10" sitting on a half-built feature): a feature that
fails any enumerated edge-case check is `PARTIAL`, never `PASS`.

## When no executable evidence exists

Emit a named tier-3 reviewer: *"A QA engineer writing a test plan from scratch for the
changed feature — enumerating happy path, every edge case, and every error path, then
executing it. Default to PARTIAL with the failing cases listed where any case is unhandled."*
