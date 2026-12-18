# The vault

The vault is a folder of your own notes. lbaton reads it for orientation and writes only inside
its `lbaton/` subfolder. The path is `$LBVAULT`, default `~/lbvault`. It works well as an Obsidian
vault, but any folder of Markdown files will do.

## Fields and the repo register

A **field** is a top-level folder of your vault: an area of work with its own repos, such as an
employer, a client or your personal projects. Your notes about it stay in that folder, written
your way. lbaton reads the ones that bear on a request, starting with preferences and tech notes.

The only thing lbaton adds is where each repo is on disk. `lbaton/repos.md` is that register and
nothing else: one property per repo.

```yaml
---
repo_acme_api: ~/work/acme/api
repo_acme_web: ~/work/acme/web
repo_personal_notes-app: ~/code/notes-app
---
```

The key is `repo_<field>_<repo>` and the value is the repo's main checkout. `<field>` is the vault
folder's name and cannot contain an underscore. The folder that contains a repo is its LTS
workspace, so repos you work on together should sit side by side. Edit the file directly to add or
remove a repo.

## Worker notes

`lbaton/workers/<repo>--<branch>.md` is the baton: head writes it, the worker keeps it current.

| Part | Written by | Holds |
|---|---|---|
| Frontmatter | helper | `status`, `field`, `repos`, `branch`, `lts_id`, `path`, `session_id`, `autonomy`, `scope`, `areas`, `parent`, `source`, `opened_while_away`, dates |
| **Brief** | head | The task, context, leads (each unverified claim is marked) and boundaries |
| **Findings** | worker | What it verified, corrections to the brief, decisions |
| **Inbox** | head | Later requests for the same worker, as a checklist |
| **Log** | worker | Short dated lines: PR opened, shipped, blocked |

Head decides between reusing and creating a worker from `scope` and `areas` alone, so it never has
to read every note in full. `lbaton/head.md` is regenerated from the worker notes.

A worktree you created yourself with LTS is not a worker. Head notices it and tells you when a
request overlaps it, but never touches or messages it. Running `/lbaton:worker` inside it turns it
into a worker with its own note.

`status` is `new` (created, not opened yet), `active`, `idle`, `shipped` or `archived`. A worker
is reused only while its branch is unmerged. After the merge its note moves to `workers/archive/`
and a new worker for similar work names it as `parent`.

## Settings

`lbaton/config.md`:

| Key | Default | Meaning |
|---|---|---|
| `default_autonomy` | `auto` | `auto`: workers start when the task is clear. `plan`: they plan with you first. Head can still choose per worker |
| `gate` | empty | Extra commands that need your approval: comma-separated regular expressions |
| `gate_allow` | empty | Commands exempt from the gate, such as a local database |
| `gate_mode` | `ask` | `ask` prompts you, `deny` blocks and tells the session to ask you in chat, `off` disables the gate |
| `head_stale_hours` | `8` | A head lock idle for this long can be taken over without asking |
| `ai_first_args` | `--session-id {session} -n {name} --permission-mode {mode} /lbaton:worker` | Arguments for a worker's first open |
| `ai_resume_args` | `--resume {session} --permission-mode {mode}` | Arguments for later opens, saved on the worktree |
| `ai_nudge_prompt` | "Head added a request to your Inbox. …" | First message when head reopens a closed worker |

## Sources and away mode

`lbaton/sources.md` (created by `lbaton init`, changed by head or with `lbaton sources set`):

| Key | Default | Meaning |
|---|---|---|
| `slack` | `off` | `on`: head reads your Slack to-dos |
| `slack_since` | set when switched on | To-dos created before this are left alone |
| `slack_me` | filled by head | Your Slack user id, to find messages that mention you |
| `slack_access` | `read` | `todo` also lets head mark a to-do done once its work is merged. Head never posts |
| `away_mentions` | `investigate` | While away, mentions and DMs may start an investigate-only worker; `off` ignores them |
| `away_max_workers` | `3` | Most new workers one away period may start |
| `tick_minutes` | `15` | How often `/lbaton:listen` checks, in watch and away mode |
| `pm`, `github` | `off` | Later sources |

`lbaton/intake/slack.md` lists every to-do head has dealt with: the decision, the worker it went
to, and a link. Delete a line to have that item offered again. `lbaton/away.md` is the report of
the last away period. A worker started from an item has `source` (the link) in its frontmatter,
and `opened_while_away: yes` when away mode started it: such a worker opens draft pull requests,
writes questions into Findings instead of waiting, and never merges.

## The gate

In head and worker sessions these need your approval, whether they are typed in the command or
sit inside a local script the command runs (a wrapper `.sh`, `.js`, `.ts` or `.py`): merging a pull request, pushing to a
protected branch or force-pushing, deploy commands (Railway, Vercel, Netlify, Fly, Wrangler,
Firebase, CDK, Pulumi, Serverless), infrastructure changes (Terraform, kubectl, Helm), AWS calls
that change services, package and image publishing, SQL clients and database migrations, and tools
from connected services that run SQL or deploy. Add your own with `gate` in `config.md`.

The gate is a safety net for honest mistakes, not a security boundary: it matches command text.

## Your own skills

Keep them in `lbaton/skills/<name>/SKILL.md`, one folder each, with any scripts beside the file.
`/lbaton:sync-skills` links each folder into the agent's skills folder, so an edit in the vault is
live at once. Names are plain: `<field>-<action>` for a skill tied to one field (`acme-deploy`), or
just an action when it applies everywhere (`create-agendas`).

To move a skill you already have into the vault, ask `/lbaton:sync-skills` to adopt it by name. A
dated backup is kept under `lbaton/.backup/`.

The core skills ship with the plugin and are updated with it. Change their behaviour through
`config.md`, not by editing them.

## Version control

Optional but useful: `git init` in the vault (no remote needed) makes every lbaton write easy to
review and undo. Ignore `lbaton/.head.lock` and `lbaton/.backup/`.
