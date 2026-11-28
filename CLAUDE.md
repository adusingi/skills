# Public skills repo

This repo is **public**. Everything committed here is visible to anyone.

- The source of each skill is `~/.claude/skills/<name>`. Edit it there, then run
  `scripts/publish.sh <name> <category>` to copy it here. Do not edit skill files
  here directly, or the next publish overwrites the change.
- `publish.sh` refuses a skill that holds a private term (names, client names,
  domains, emails, tokens). The term list is `~/.config/skills-publish/denylist`
  and never goes in this repo. Fix the source skill so it is generic; do not
  weaken the check.
- Run `scripts/publish.sh --check` before every commit.
- Each new skill needs a row in the README table, under its category.
- Bump `version` in `.claude-plugin/plugin.json` when you publish (minor for a
  new skill, patch for a fix). Plugin installs update only when it changes.
- Do not publish third-party skills (vendor or other people's skills) unless
  their license allows it and the README credits the author.
