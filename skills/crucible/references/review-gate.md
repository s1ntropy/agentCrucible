# The review gate (pre-generation)

An **opt-in** step that runs *before* crucible compiles the loop prompt. When the user asks
for it, crucible first interrogates the provided design/spec/plan docs against a review
rubric, surfaces every **unmade decision** as a question, and **refuses to emit the loop
prompt until those decisions are resolved**. The resolved decisions then feed the
compilation.

This inverts crucible's normal posture. By default the skill never stalls — it infers a
sensible interpretation, logs it, and proceeds (see SKILL.md Step 1). The review gate is the
deliberate exception: when the user opts in, the whole point is to lock the plan's decisions
*before* looping, so here crucible does block — but only on genuine unmade decisions the
rubric surfaces, never on everything.

## When it runs

Only when the user's request carries a `REVIEW:` directive. Syntax mirrors `FOCUS:`:

- `REVIEW: design` — design-review gate only
- `REVIEW: eng` — engineering-review gate only
- `REVIEW: design, eng` — both

No `REVIEW:` directive → no gate; crucible behaves exactly as before. The gate is off by
default so existing behavior is unchanged.

## Inputs it needs

The gate reviews **docs the user provides** (a design doc, spec, plan, PRD, or a path/link to
one). If `REVIEW:` is set but no doc is provided or pointed to, that is the one legitimate
place crucible blocks for input: ask the user for the doc, then run the gate. Do not
review-gate an empty plan — there is nothing to interrogate.

## The rubric (mined from the bundled gstack skills — used as text, not invoked)

The gate does **not** shell out to gstack. The executing environment may not have gstack, and
these skills are heavily environment-coupled. Instead, use the bundled skill text as the
*source of what to interrogate*. Read the "When to invoke this skill" and the review-body
sections of:

- `gstack/plan-design-review/SKILL.md` — the **design** rubric
- `gstack/plan-eng-review/SKILL.md` — the **eng** rubric

Then audit the doc for **missing decisions** along these dimensions:

**Design gate (`plan-design-review`)** — find design decisions the doc has *not* made:
- Interactive states defined: loading, empty, error, success (not just the happy path).
- Visual hierarchy: which action is primary; what dominates each screen.
- Design-system adherence: tokens/spacing/typography named, not left to improvisation.
- Responsive/adaptive behavior across the target breakpoints or devices.
- Interaction feedback and perceived latency (optimistic UI, skeletons, disabled states).
- Copy/voice and accessibility basics (labels, focus order, contrast, keyboard).

**Eng gate (`plan-eng-review`)** — find engineering decisions the doc has *not* locked:
- Architecture and data flow: where state lives, boundaries, the shape of the main path.
- Edge cases and failure modes: what happens on empty/malformed/concurrent/partial input.
- Error handling and retry/rollback semantics for anything that can fail mid-way.
- Test coverage intent: what proves this correct; what is deliberately not covered.
- Performance envelope: the budget/percentile that matters, and where it could regress.
- Migration/back-compat and rollout, when the change touches existing data or contracts.

For each dimension, classify the doc as **decided** (the doc states the choice) or **open**
(the doc is silent or ambiguous). Only *open* items become gate questions. A doc that has
genuinely made a decision is not re-litigated.

## Surfacing questions

Ask the open decisions with the host's interactive question mechanism when one is available
(for example, Claude Code `AskUserQuestion` or Codex `request_user_input`). If no question
tool is available, ask the decision questions in concise prose and stop until the user
answers. One decision per question; always carry a recommended default so the user can move
fast. Batch to the host tool's limits; if there are more open decisions, ask in sequential
batches rather than dropping any.

Keep the bar honest: only surface a decision that would actually change what gets built or
what "done" means. Do not manufacture questions to look thorough — an over-long gate trains
the user to rubber-stamp it.

## The gate condition

Do **not** proceed to Step 2 (lens selection) or emit any loop prompt until **every surfaced
decision is resolved** — either answered, or explicitly deferred by the user to a stated
default. This is the literal "prompt is not generated until the review questions are
answered" requirement. If the user declines to answer a decision, record the default they
accepted; silence is not resolution.

## Folding answers into the compile

Each resolved decision maps into the existing compilation blocks — the gate does not invent a
new output section, it *feeds* the ones crucible already emits:

- Decision that fixes an **invariant** ("must stay offline-first", "English is the reference
  variant") → **HARD CONSTRAINT** (Step 1 / template).
- Decision that defines **what counts as correct/matching/done** (the acceptance standard
  itself) → **DEFINITION RISK** (Step 6 oracle block) — the loop can't catch it being wrong.
- Decision that adds a concrete, checkable **acceptance property** ("empty state shows the
  onboarding card", "writes retry 3× then surface an error toast") → a new **check**, tagged
  with its dimension (`[Cn|design]` or `[Cn|eng]`) and pushed to the strongest feasible tier
  in Step 4.
- A chosen-but-reversible **interpretation** → an **ASSUMPTION** in the ledger.

After folding, continue the normal procedure (Step 2 onward). The generated prompt stays
fully self-contained: the review happened here, at generation time; its *outcomes* are baked
into the ledger, and the loop agent never needs the docs, gstack, or this gate.

## Note in the hand-off summary

In the post-emit note to the user (SKILL.md Step 7), state that the review gate ran, which
rubric(s), how many decisions it surfaced, and which resolved decisions became hard
constraints, definition risks, or checks — so the user can see the review's fingerprints on
the ledger.
