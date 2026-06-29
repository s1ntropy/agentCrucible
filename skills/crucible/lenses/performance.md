# Lens: performance

**gstack source:** `gstack/benchmark/SKILL.md` (Performance regression detection — baselines
for page load times, Core Web Vitals, and resource sizes; before/after comparison; trend
tracking.)

Apply when the task affects user-perceived latency, payload/bundle size, hot paths, data
access at scale, or render performance — or whenever the user puts `performance` in FOCUS.

## Candidate checks (decompose to the ones the task actually implicates)

| candidate assertion | method (self-contained, no gstack) | tier |
|---|---|---|
| Key page/route meets a stated load-time / Core Web Vitals budget. | run Lighthouse / web-vitals against the route; assert LCP/CLS/TBT under budget | executable |
| Bundle/artifact size did not regress beyond a threshold vs baseline. | build and compare bundle report (`webpack-bundle-analyzer`/`source-map-explorer`/`du`) against the recorded baseline | executable |
| No N+1 query / unbounded loop on the changed data path. | inspect the query path; add a test asserting query count is bounded for N rows | inspection / executable |
| List/collection endpoints are paginated or bounded (no unbounded result sets). | inspect the endpoint for a limit; test that a large dataset returns a bounded page | inspection / executable |
| Hot path has no obvious quadratic blowup or repeated expensive work in a loop. | inspect the algorithm; micro-benchmark with a large input and assert scaling | review / executable |
| Expensive results are cached/memoized where the access pattern warrants it. | inspect for caching on repeated identical work; confirm invalidation correctness | inspection |
| Large responses are streamed/compressed rather than fully buffered. | inspect transfer handling; confirm gzip/br + streaming for large payloads | inspection |

## Anchoring

Performance checks are strongest at tier 1 because they produce **numbers**. Prefer a
measured before/after with an explicit budget over a qualitative "feels fast". If no
baseline exists, the first WORK step is to record one, then assert "no regression vs
baseline".

## When no executable evidence exists

Emit a named tier-3 reviewer: *"A performance reviewer reading the changed hot paths for
N+1 queries, unbounded result sets, quadratic loops, and missing pagination/caching.
Estimate cost as a function of input size; default to FAIL if scaling is unproven."*
