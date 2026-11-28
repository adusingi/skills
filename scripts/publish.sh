#!/usr/bin/env bash
# publish.sh — copy a skill from your local skills folder into this repo.
#
# Usage:
#   scripts/publish.sh <skill-name> <category>     # e.g. site-search web
#   scripts/publish.sh --check                     # scan every skill in the repo
#
# Source folder: $SKILLS_SRC (default ~/.claude/skills).
# The copy is refused when the skill contains a private term. Terms are
# extended regexes, one per line, in $SKILLS_DENYLIST
# (default ~/.config/skills-publish/denylist). That file stays out of the repo.
# Emails and common token shapes are always refused.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SRC="${SKILLS_SRC:-$HOME/.claude/skills}"
DENY="${SKILLS_DENYLIST:-$HOME/.config/skills-publish/denylist}"
BUILTIN='[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}|gh[opsu]_[A-Za-z0-9]{20,}|sk-[A-Za-z0-9_-]{20,}|AKIA[0-9A-Z]{16}|xox[abp]-[A-Za-z0-9-]+'

die() { echo "error: $*" >&2; exit 1; }

scan() {  # scan <dir>: exit 1 and print hits when private terms are found
  local dir="$1" pattern="$BUILTIN"
  if [ -f "$DENY" ]; then
    while IFS= read -r t; do
      [ -n "$t" ] && [ "${t#\#}" = "$t" ] && pattern="$pattern|$t"
    done < "$DENY"
  else
    echo "warning: no denylist at $DENY — only emails and tokens are checked" >&2
  fi
  if grep -rInE -i "$pattern" "$dir"; then
    echo "error: private terms found above — make the skill generic first" >&2
    return 1
  fi
}

if [ "${1:-}" = "--check" ]; then
  scan "$ROOT/skills" && echo "ok: no private terms"
  exit
fi

[ $# -eq 2 ] || { sed -n '2,12p' "$0" | sed 's/^# \{0,1\}//'; exit 1; }
name="$1"; cat="$2"
[ -f "$SRC/$name/SKILL.md" ] || die "no skill at $SRC/$name"
[[ "$cat" =~ ^[a-z0-9-]+$ ]] || die "category must be lowercase-kebab"

scan "$SRC/$name"

dest="$ROOT/skills/$cat/$name"
rm -rf "$dest"; mkdir -p "$(dirname "$dest")"
cp -R "$SRC/$name" "$dest"
find "$dest" \( -name .DS_Store -o -name '*.local.*' \) -delete

python3 - "$ROOT/.claude-plugin/plugin.json" "./skills/$cat/$name" <<'PY'
import json, sys
path, entry = sys.argv[1], sys.argv[2]
data = json.load(open(path))
skills = [s for s in data["skills"] if not s.endswith("/" + entry.rsplit("/", 1)[1])]
skills.append(entry)
data["skills"] = sorted(skills)
open(path, "w").write(json.dumps(data, indent=2) + "\n")
PY

echo "published $name -> skills/$cat/$name"
echo "next: add it to the README table, review 'git diff', then commit"
