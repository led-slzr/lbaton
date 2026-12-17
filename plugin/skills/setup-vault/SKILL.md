---
name: setup-vault
description: Create or adapt the knowledge base (LBVault, default ~/lbvault) so the lbaton head and worker skills can use it - the lbaton/ folder, a register of where each repo is on disk, optional local git. Use when the user invokes /lbaton:setup-vault, or asks to set up, migrate or re-check their lbaton vault.
---

# lbaton setup-vault

The vault is the user's own knowledge base: notes they wrote, organised their way. lbaton reads it
for a jump start and writes only inside `<vault>/lbaton/`. Your job is to add that one folder and
register where each repo lives on disk. Nothing else: do not summarise, copy or reorganise the
user's notes.

The vault path is `$LBVAULT`, default `~/lbvault`.

## 1. Look first

```sh
lbaton vault
```

- **`state: ready`:** check the register against section 3. If it is complete, say that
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

This creates `lbaton/workers`, `lbaton/workers/archive`, `lbaton/skills`, `lbaton/repos.md` (the
register, empty) and `lbaton/config.md` (settings, explained inside the file). It never overwrites.

If `lbaton/skills/` holds empty placeholder files such as `head.md` or `worker.md`, tell the user:
the core skills ship with the plugin and are not edited in the vault, and custom skills are folders
(`lbaton/skills/<name>/SKILL.md`). Remove the empty placeholders only after they agree.

## 3. Register the repos

A **field** is a top-level folder of the vault: an area of work with its own repos, such as an
employer, a client or personal projects. lbaton only needs to know where each field's repos are on
disk. That is the whole register, `lbaton/repos.md`: one property per repo and no other text.

```yaml
---
repo_acme_api: ~/work/acme/api
repo_acme_web: ~/work/acme/web
repo_personal_notes-app: ~/code/notes-app
---
```

The key is `repo_<field>_<repo>`; the value is the repo's main checkout. Add entries with:

```sh
lbaton repo add <field> <repo> <path>
```

- `<field>` must match the vault folder's name and cannot contain an underscore.
- Find the repos from the user's notes and from where they keep their code
  (`lts --dir <folder> ls` lists the repos in a folder). Register the ones they work in; ask when
  unsure. The user can add more later by editing the file.
- The folder that contains a repo is its LTS workspace, so repos of one field that are worked on
  together should sit in the same folder.

Check each one: `lts --dir <folder containing the repo> ls --json` should succeed and list it.

Settings that are not about a repo (default autonomy for new workers, extra commands that need
approval) live in `lbaton/config.md`. Leave the defaults unless the user asks.

## 4. Optional: local git

Ask once whether they want the vault under local git (no remote), so lbaton's writes are easy to
review and undo. If yes and it is not a repository yet: `git init`, add a `.gitignore` for editor
state (for Obsidian: `.obsidian/workspace*.json`, `.trash/`) plus `lbaton/.head.lock` and
`lbaton/.backup/`, and make one initial commit. Do not add a remote and never push.

## 5. Finish

Run `lbaton vault` and `lbaton repos`, show the result, and tell the user the next steps:
`/lbaton:sync-skills` if they have custom skills, and `/lbaton:head` to start working.
