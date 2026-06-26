# Lens: ux

**gstack source:** `gstack/design-review/SKILL.md` (Designer's eye QA — visual
inconsistency, spacing issues, hierarchy problems, AI-slop patterns, slow interactions) and
`gstack/ios-design-review/SKILL.md` for native iOS surfaces.

Apply when the task ships a user-facing interface (web or native) — or whenever the user
puts `ux` (or `design`) in FOCUS.

## Candidate checks (decompose to the ones the task actually implicates)

| candidate assertion | method (self-contained, no gstack) | tier |
|---|---|---|
| Every interactive state exists: loading, empty, error, success. | exercise each state in the running UI / screenshots; assert all four render, not just the happy path | inspection |
| Spacing/typography/color follow the design system; no ad-hoc one-off values. | grep for inline/magic style values; compare against tokens/theme | inspection |
| Visual hierarchy is correct: primary action is dominant; no competing emphasis. | screenshot review against the named hierarchy intent | review |
| No "AI slop" patterns (generic gradients, centered-everything, placeholder copy, emoji-as-icons where unintended). | fresh-eyes screenshot review naming each slop pattern | review |
| Interactions are responsive (no jank/blocking spinner on common actions). | interact and observe; confirm perceived latency under threshold or optimistic UI | inspection |
| Accessibility basics: labels on inputs, focus order, contrast, keyboard operability. | run an a11y checker (axe / Lighthouse a11y); assert 0 critical violations | executable |
| Responsive across target breakpoints (or device sizes for iOS); no overflow/clipping. | render at each breakpoint/device; assert no clipped or overlapping content | inspection |
| Copy is clear, consistent in voice, and free of dev placeholders. | read all surfaced strings; assert no "lorem"/"TODO"/debug text | inspection |

## When no executable evidence exists

Most UX checks bottom out at tier 2 (inspect the rendered artifact / screenshots) or tier 3
review — call this out, since "feels polished" cannot be made fully executable. Emit a named
tier-3 reviewer: *"A designer doing a fresh-eyes pass on the rendered screens — hunting
inconsistent spacing/hierarchy, missing loading/empty/error states, AI-slop patterns, and
a11y gaps. Default to PARTIAL/FAIL where a state or standard is unmet."* a11y is the one
sub-dimension that can usually be pushed to tier 1 — prefer that.
