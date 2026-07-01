# agentCrucible

A Claude Code **plugin** for turning fuzzy "work until it's good" requests into rigorous,
evidence-gated loops — and for keeping their evaluation lenses fresh. This repo is both the
plugin (`crucible`) and its own marketplace (`agent-crucible`).

The plugin bundles two skills:

- **`crucible`** — compiles a task + success criteria into a self-contained loop prompt you
  copy into a separate agent via `/loop`.
- **`sync-gstack`** — refreshes the gstack skill catalog crucible uses as evaluation lenses.

## Install

Add this repo as a marketplace, then install the plugin:

```
/plugin marketplace add {repoRoot}/agentCrucible
/plugin install crucible@agent-crucible
```

(Replace `{repoRoot}/agentCrucible` with the GitHub `owner/repo` once published, or use a git
URL / local path — `/plugin marketplace add ./agentCrucible` works for local dev.)

Once installed the skills are available in every project, namespaced under the plugin:
`/crucible:crucible` and `/crucible:sync-gstack`.

## The workflow

```
> /crucible:crucible Add multi-language support to the web app and iOS. English is the
>           strict reference variant. FOCUS: ux, quality-control
```

Crucible reads your requirements, picks the appropriate gstack skills as lenses, compiles
your criteria into binary evidence-gated checks, and prints a **self-contained loop prompt**.
You copy that prompt and hand it to your project's agent:

```
> /loop <paste the crucible-generated prompt>
```

The executing agent runs elsewhere and has no access to this repo or gstack, so the prompt
embeds everything it needs — every check, its method, the protocol, the ledger, the
termination rule.

### Optional: gate on a design/eng review first

Add a `REVIEW:` directive to make crucible interrogate your design/spec docs **before** it
generates anything:

```
> /crucible:crucible <task…> REVIEW: design, eng
>           (attach or point at your design doc / spec / plan)
```

With `REVIEW:` set, crucible reads your docs, uses the bundled `plan-design-review` /
`plan-eng-review` rubrics to find every **unmade** design or engineering decision, and asks
you about each one. It **will not emit the loop prompt until those decisions are resolved**;
your answers are folded into the ledger as hard constraints, definition risks, or checks.
The gate is off unless you ask for it — no `REVIEW:` directive means crucible compiles
straight through as before. It runs entirely here (no gstack install required); the emitted
prompt stays self-contained.

## Why crucible exists

The common "do the work, score it 1–10, stop at 8+" loop leans on its weakest step: the
agent grading its own work with an unanchored number. It stops when the agent *feels* done
(a defect escapes — e.g. an 8/10 on a half-built feature) or never stops (nothing
self-rates high enough). Crucible replaces self-scoring with **evidence-gated checks**,
gives the loop a **memory** so it stops oscillating, and **bounds** it with an honest
non-completion exit (`STOP-SHORT`).

The core ideas, in one breath: compile fuzzy criteria into binary checks before looping
(pre-registration); verify with the strongest available evidence — executable check >
artifact inspection > adversarial review > self-assessment, never a bare score; use a
status vocabulary (PASS/FAIL/PARTIAL/BLOCKED/UNVERIFIABLE) instead of 1–10; carry a ledger
so a regression guard catches oscillation; select each pass by leverage, not "weakest
first"; stop only when every check PASSes with evidence, or stop short honestly when
blocked or out of budget.

## Lenses and gstack

Default coverage is **correctness + regression**. A `FOCUS` list adds dimension-specific
checks: `FOCUS: security, performance, ux`. Each lens maps a dimension onto one or more
gstack skills and turns that skill's review intent into crucible checks — a *check
generator*, not a separate agent (one control loop, no agent-coordination tax). Lens checks
that can't be made executable become *named adversarial reviewers* in the generated prompt.

| lens | gstack source |
|---|---|
| security | `cso` |
| performance | `benchmark` |
| ux | `design-review`, `ios-design-review` |
| quality-control | `qa`, `qa-only`, `health` |
| design-pattern | `review`, `health` |

The `gstack/` catalog (under the crucible skill) was extracted from
<https://github.com/garrytan/gstack.git> — only the `SKILL.md` definitions, with the clone
purged. Run **`/crucible:sync-gstack`** to refresh it.

## Layout

```
agentCrucible/
├── README.md
├── .claude-plugin/
│   ├── plugin.json              # the crucible plugin manifest
│   └── marketplace.json         # this repo as its own marketplace (agent-crucible)
└── skills/
    ├── crucible/
    │   ├── SKILL.md                  # the generator
    │   ├── references/protocol.md    # the engine spec
    │   ├── templates/loop-prompt.md  # the self-contained prompt crucible emits
    │   ├── lenses/                   # dimension -> gstack-skill check generators
    │   ├── examples/i18n.md          # worked compilation
    │   └── gstack/                   # extracted gstack catalog (INDEX.md + <skill>/SKILL.md)
    └── sync-gstack/
        ├── SKILL.md
        └── bin/sync-gstack.sh        # re-clone, extract, reindex, purge
```
