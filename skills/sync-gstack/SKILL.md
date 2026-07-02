---
name: sync-gstack
description: Refresh the local gstack skill catalog that crucible uses as evaluation lenses. Re-clones gstack, extracts every skill's SKILL.md definition into crucible/gstack/, captures the version, regenerates the INDEX, and purges the clone. Use when the user wants to update/refresh/sync gstack, pull the latest gstack skills or lenses, or after gstack ships a new version. Run it before a crucible compilation if the catalog looks stale.
---

# sync-gstack — refresh the gstack lens catalog

Crucible selects evaluation lenses from a local copy of the gstack skill catalog at
`../crucible/gstack/`. That copy is just the extracted `SKILL.md` definitions (no gstack
runtime). This skill refreshes it from upstream.

## What it does

1. Shallow-clones gstack into a temp dir.
2. Extracts every skill's `SKILL.md` (preserving relative paths) into the sibling
   crucible skill's `crucible/gstack/`.
3. Captures the upstream `VERSION` to `gstack/GSTACK_VERSION`.
4. Regenerates `gstack/INDEX.md` (one line per skill: name + description) so crucible can
   scan it to pick lenses.
5. Purges the clone (only the `SKILL.md` definitions are kept).

## How to run it

When installed as a Claude Code plugin:

```bash
bash "${CLAUDE_PLUGIN_ROOT}/skills/sync-gstack/bin/sync-gstack.sh"
```

When installed as Codex skills:

```bash
bash "${CODEX_HOME:-$HOME/.codex}/skills/sync-gstack/bin/sync-gstack.sh"
```

Pass a different source if needed:

```bash
bash "${CODEX_HOME:-$HOME/.codex}/skills/sync-gstack/bin/sync-gstack.sh" https://github.com/garrytan/gstack.git
```

(`CLAUDE_PLUGIN_ROOT` is set by Claude Code to this plugin's install directory. `CODEX_HOME`
defaults to `~/.codex` when unset. If you are running the script directly from a checkout
instead, use the path to `skills/sync-gstack/bin/sync-gstack.sh` in that checkout.)

The script resolves its own location (symlink-safe), writes only inside the crucible
skill's `gstack/` directory, and cleans up the clone on exit even if it fails. It is
idempotent — running it again just re-extracts the latest.

## After running

Report the version and skill count the script prints (e.g. "synced gstack v1.58.5.0 — 59
skills"). If a new evaluation-flavored skill appeared in the catalog that isn't yet mapped
in `crucible/lenses/`, mention it — it may be worth adding as a lens. Then the catalog is
ready for the next crucible compilation.

## Notes

- Requires `git` and network access to the gstack remote.
- Only `SKILL.md` files are extracted; gstack's `bin/` scripts and templates are not needed
  (crucible mines the skill's review intent, not its runtime).
- This does **not** install gstack as runnable skills — it only refreshes crucible's
  read-only reference catalog.
