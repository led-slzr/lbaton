---
name: sync-skills
description: Make the custom skills kept in the knowledge base (<vault>/lbaton/skills/<name>/) available to the coding agent by linking them into its skills folder, and report new, changed, conflicting or removed ones. Use when the user invokes /lbaton:sync-skills, adds or renames a custom skill in the vault, or asks why a vault skill is not showing up.
---

# lbaton sync-skills

Custom skills live in the vault, one folder each: `<vault>/lbaton/skills/<name>/SKILL.md` plus any
scripts or references beside it. The vault is the source of truth because that is where the user
reads and edits them. The agent's skills folder only holds links to those folders, so an edit in
the vault takes effect immediately and there is nothing to copy.

Names are plain (`acme-deploy`, `create-agendas`), with no `lbaton:` prefix. A name can carry a
field (`<field>-<action>`) or stand alone when it applies everywhere.

## Run it

```sh
lbaton sync-skills --dry-run     # show what would change
lbaton sync-skills               # do it
```

Read the lines it prints and tell the user what happened:

| Line | Meaning | What to do |
|---|---|---|
| `linked` / `relinked` | Skill is now available | Nothing |
| `ok` | Already linked | Nothing |
| `pruned` | The vault folder is gone, so its dead link was removed | Nothing |
| `skipped: … (no SKILL.md)` | Folder without a skill file | Ask whether it is unfinished or should go |
| `skipped: … (frontmatter name …)` | `name:` does not match the folder name | Fix the `name:` line or the folder name, with the user's agreement |
| `skipped: … (no description)` | Missing `description:` | Write one with the user: what it does and when to use it |
| `conflict: … real folder exists` | The agent already has its own skill with that name | See adopting below; never delete either copy on your own |

Exit code 5 means some skills had problems; the rest were still synced.

By default the target is Claude Code's personal skills folder (`~/.claude/skills`, or
`$CLAUDE_CONFIG_DIR/skills`). For another agent pass `--target <its skills folder>`.

In a running Claude Code session new links are picked up live; if a skill does not appear, run
`/reload-skills`.

## Adopting an existing skill into the vault

When the user wants a skill that currently lives in the agent's folder to be managed from the vault:

```sh
lbaton sync-skills --adopt <name> --dry-run
lbaton sync-skills --adopt <name>
```

This copies the folder into the vault, keeps a dated backup under `<vault>/lbaton/.backup/`, and
replaces the original with a link. Do it one skill at a time, only for skills the user names, and
check afterwards that the skill still loads.

## Improving a custom skill

You may edit custom skills in the vault when the user asks, or propose an edit when one misfired in
practice. Keep the frontmatter to `name` and `description` unless a field is needed, keep
`description` specific about when to use the skill, and leave the user's wording alone outside the
part you are fixing. The five core lbaton skills ship with the plugin and are not edited here;
settings for them live in `<vault>/lbaton/config.md` and the field files.
