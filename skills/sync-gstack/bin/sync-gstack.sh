#!/usr/bin/env bash
#
# sync-gstack — refresh the gstack skill catalog crucible uses as lenses.
#
# Clones gstack, extracts every skill's SKILL.md (definitions only, no bin/ runtime)
# into crucible/gstack/, captures the version, regenerates INDEX.md, then purges the
# clone. Idempotent: safe to run repeatedly.
#
# Usage: sync-gstack.sh [GSTACK_GIT_URL]
#   GSTACK_GIT_URL defaults to https://github.com/garrytan/gstack.git
set -euo pipefail

GSTACK_URL="${1:-https://github.com/garrytan/gstack.git}"

# Resolve this script's real directory (handles symlinks), then the crucible catalog dir.
SOURCE="${BASH_SOURCE[0]}"
while [ -h "$SOURCE" ]; do
  DIR="$(cd -P "$(dirname "$SOURCE")" >/dev/null 2>&1 && pwd)"
  SOURCE="$(readlink "$SOURCE")"
  [[ $SOURCE != /* ]] && SOURCE="$DIR/$SOURCE"
done
BIN_DIR="$(cd -P "$(dirname "$SOURCE")" >/dev/null 2>&1 && pwd)"
# bin/ -> sync-gstack/ -> skills/ ; crucible catalog is skills/crucible/gstack
DST="$(cd "$BIN_DIR/../../crucible" && pwd)/gstack"

TMP="$(mktemp -d "${TMPDIR:-/tmp}/gstack-sync.XXXXXX")"
cleanup() { rm -rf "$TMP"; }
trap cleanup EXIT

echo "→ cloning $GSTACK_URL (shallow)…"
git clone --depth 1 "$GSTACK_URL" "$TMP/gstack" >/dev/null 2>&1

SRC="$TMP/gstack"
echo "→ extracting SKILL.md definitions into $DST …"
rm -rf "$DST"
mkdir -p "$DST"
(
  cd "$SRC"
  # Every directory that contains a SKILL.md is a skill; preserve relative paths.
  find . -name SKILL.md -not -path '*/.git/*' | sed 's#^\./##' | while read -r f; do
    mkdir -p "$DST/$(dirname "$f")"
    cp "$f" "$DST/$f"
  done
)
# Provenance
[ -f "$SRC/VERSION" ] && cp "$SRC/VERSION" "$DST/GSTACK_VERSION" || echo "unknown" > "$DST/GSTACK_VERSION"
VER="$(cat "$DST/GSTACK_VERSION")"
COUNT="$(find "$DST" -name SKILL.md | wc -l | tr -d ' ')"

echo "→ regenerating INDEX.md …"
{
  echo "# gstack skill catalog (extracted definitions)"
  echo
  echo "Source: $GSTACK_URL @ v$VER"
  echo "Extracted: SKILL.md definitions only (no bin/ runtime). The clone was purged after extraction."
  echo "Refresh with the sync-gstack skill."
  echo
  echo "Crucible reads this catalog to pick the evaluation lenses appropriate to a task's"
  echo "requirements. Each entry is a check generator: its review intent becomes binary checks"
  echo "in COMPILE, or — when no executable evidence exists — a named tier-3 adversarial reviewer."
  echo
  echo "| skill | description |"
  echo "|---|---|"
  ( cd "$DST" && find . -name SKILL.md | sed 's#/SKILL.md##; s#^\./##' | sort | while read -r s; do
      desc=$(awk '/^---/{c++; next} c==1 && /^description:/{sub(/^description:[[:space:]]*/,""); gsub(/^"|"$/,""); print; exit}' "$s/SKILL.md")
      echo "| \`$s\` | $desc |"
    done )
} > "$DST/INDEX.md"

echo "✓ synced gstack v$VER — $COUNT skills extracted to $DST"
echo "  clone purged: $TMP removed on exit."
