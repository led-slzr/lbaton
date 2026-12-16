# The vault

The vault is a folder of your own notes. lbaton reads it for orientation and writes only inside
its `lbaton/` subfolder. The path is `$LBVAULT`, default `~/lbvault`. It works well as an Obsidian
vault, but any folder of Markdown files will do.

## Field files

A field is an area of work with its own repos and rules: an employer, a client, your personal
projects. `lbaton/fields/<field>.md` tells head where that work lives.

```markdown
---
workspace: ~/work/acme
repos: api, web
notes: acme/preferences.md, acme/tech stack.md
default_autonomy: auto
gate: make +release
gate_allow: psql .*localhost
---
Acme is the day job. `api` is the backend, `web` is the customer site …
```

| Key | Meaning |
|---|---|
| `workspace` | The LTS workspace: the folder that contains the repos |
| `repos` | Repos lbaton may work in, most important first |
| `notes` | The few notes head reads first for this field, relative to the vault |
| `default_autonomy` | `auto` or `plan` for new workers |
| `gate` | Extra commands that need your approval here: comma-separated regular expressions |
| `gate_allow` | Commands exempt from the gate here, such as a local database |

The text below the frontmatter is a short orientation in your own words. Link to your notes
instead of copying them.

Frontmatter is deliberately flat (`key: value`, one line each) so the helper can read it without a
YAML parser.

## Worker notes

`lbaton/workers/<repo>--<branch>.md` is the baton: head writes it, the worker keeps it current.

| Part | Written by | Holds |
|---|---|---|
| Frontmatter | helper | `status`, `field`, `repos`, `branch`, `lts_id`, `path`, `session_id`, `autonomy`, `scope`, `areas`, `parent`, dates |
| **Brief** | head | The task, context, leads (each unverified claim is marked) and boundaries |
| **Findings** | worker | What it verified, corrections to the brief, decisions |
| **Inbox** | head | Later requests for the same worker, as a checklist |
| **Log** | worker | Short dated lines: PR opened, shipped, blocked |

Head decides between reusing and creating a worker from `scope` and `areas` alone, so it never has
to read every note in full. `lbaton/head.md` is regenerated from the worker notes.

`status` is `new` (created, not opened yet), `active`, `idle`, `shipped` or `archived`. A worker
is reused only while its branch is unmerged. After the merge its note moves to `workers/archive/`
and a new worker for similar work names it as `parent`.

## Settings

`lbaton/config.md`:

| Key | Default | Meaning |
|---|---|---|
| `gate_mode` | `ask` | `ask` prompts you, `deny` blocks and tells the session to ask you in chat, `off` disables the gate |
| `head_stale_hours` | `8` | A head lock idle for this long can be taken over without asking |
| `ai_first_args` | `--session-id {session} -n {name} --permission-mode {mode} /lbaton:worker` | Arguments for a worker's first open |
| `ai_resume_args` | `--resume {session} --permission-mode {mode}` | Arguments for later opens, saved on the worktree |
| `ai_nudge_prompt` | "Head added a request to your Inbox. …" | First message when head reopens a closed worker |

## The gate

In head and worker sessions these need your approval: merging a pull request, pushing to a
protected branch or force-pushing, deploy commands (Railway, Vercel, Netlify, Fly, Wrangler,
Firebase, CDK, Pulumi, Serverless), infrastructure changes (Terraform, kubectl, Helm), AWS calls
that change services, package and image publishing, SQL clients and database migrations, and tools
from connected services that run SQL or deploy. Check any command with
`lbaton gate-check "<command>" [--field <field>]`.

The gate is a safety net for honest mistakes, not a security boundary: it matches command text.

## Your own skills

Keep them in `lbaton/skills/<name>/SKILL.md`, one folder each, with any scripts beside the file.
`/lbaton:sync-skills` links each folder into the agent's skills folder, so an edit in the vault is
live at once. Names are plain: `<field>-<action>` for a skill tied to one field (`acme-deploy`), or
just an action when it applies everywhere (`create-agendas`).

To move a skill you already have into the vault: `lbaton sync-skills --adopt <name>`. A dated
backup is kept under `lbaton/.backup/`.

The five core skills ship with the plugin and are updated with it. Change their behaviour through
the field files and `config.md`, not by editing them.

## Version control

Optional but useful: `git init` in the vault (no remote needed) makes every lbaton write easy to
review and undo. Ignore `lbaton/.head.lock` and `lbaton/.backup/`.
