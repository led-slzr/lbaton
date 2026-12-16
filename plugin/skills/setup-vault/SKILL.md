---
name: setup-vault
description: Create or adapt the knowledge base (LBVault, default ~/lbvault) so the lbaton head and worker skills can use it - the lbaton/ folder, one field file per area of work, optional local git. Use when the user invokes /lbaton:setup-vault, or asks to set up, migrate or re-check their lbaton vault.
---

# lbaton setup-vault

The vault is the user's own knowledge base: notes they wrote, organised their way. lbaton reads it
for a jump start and writes only inside `<vault>/lbaton/`. Your job is to add that one folder and
describe each area of the user's work in a small **field file**, without reorganising their notes.

The vault path is `$LBVAULT`, default `~/lbvault`.

## 1. Look first

```sh
lbaton vault
```

- **`state: ready`:** check the field files against section 3. If they are complete, say that
  nothing needs doing and mention `/lbaton:critique-vault` for improving the notes themselves. Fix
  only what is missing.
- **`state: not-set-up`:** a folder exists. List its top two levels and read enough to understand
  how the user organises it. Their top-level folders are usually the fields.
- **`state: missing`:** ask whether they already keep notes somewhere (an Obsidian vault, a docs
  folder). If yes, either set `LBVAULT` to it or copy it to `~/lbvault`, as they prefer. If no,
  create `~/lbvault` and one folder per field they name.

Never move, rename or rewrite the user's existing notes without asking. If something really should
change to work well (for example a note that mixes two unrelated fields), propose it and let them
decide.

## 2. Create the lbaton folder

```sh
lbaton init
```

This creates `lbaton/fields`, `lbaton/workers`, `lbaton/workers/archive`, `lbaton/skills` and
`lbaton/config.md` (settings, explained inside the file). It never overwrites.

If `lbaton/skills/` holds empty placeholder files such as `head.md` or `worker.md`, tell the user:
the core skills ship with the plugin and are not edited in the vault, and custom skills are folders
(`lbaton/skills/<name>/SKILL.md`). Remove the empty placeholders only after they agree.

## 3. One field file per area of work

A field is an area with its own repos and rules: an employer, a client, personal projects. For each:

```sh
lbaton field new <name> workspace=<folder that contains the repos> repos=<a,b,c> \
  notes=<notes to read first, relative to the vault> default_autonomy=<auto|plan>
```

Fill the keys from what you can verify, and ask for what you cannot:

| Key | Meaning | How to find it |
|---|---|---|
| `workspace` | The LTS workspace folder: the directory that contains the repos | Ask, or look for where the repos live; `lts --dir <folder> ls` must list them |
| `repos` | The repos lbaton may work in, most important first | From the user's notes and `lts ls` |
| `notes` | Two to five notes head should read first for this field | The user's own preference and tech-stack notes |
| `default_autonomy` | `auto` or `plan` for new workers | `auto` unless the user wants to approve plans first |
| `gate` | Extra command patterns (regular expressions, comma-separated) that need approval here | Deploy or data commands specific to this field |
| `gate_allow` | Patterns exempt from the gate, such as a local database | Only when the user asks |

Then write the body of the field file: a short orientation in plain sentences (which repo is which,
how things are deployed, naming and review rules), linking to the user's notes with `[[wikilinks]]`
instead of copying them. Keep it under about 30 lines. Mark anything you inferred and did not
confirm.

Check each field: `lts --dir <workspace> ls --json` should succeed and list its repos.

## 4. Optional: local git

Ask once whether they want the vault under local git (no remote), so lbaton's writes are easy to
review and undo. If yes and it is not a repository yet: `git init`, add a `.gitignore` for editor
state (for Obsidian: `.obsidian/workspace*.json`, `.trash/`) plus `lbaton/.head.lock` and
`lbaton/.backup/`, and make one initial commit. Do not add a remote and never push.

## 5. Finish

Run `lbaton vault` and `lbaton fields`, show the result, and tell the user the next steps:
`/lbaton:sync-skills` if they have custom skills, and `/lbaton:head` to start working.
