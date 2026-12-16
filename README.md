# lbaton

**Pass the baton between AI sessions.** A *head* session takes your request, checks your own
knowledge base for context, and hands the task to a *worker* session in its own git worktree, with
a written brief. If a worker already covers that part of the code, head reuses it instead of
starting from zero. You talk to the worker; head stays small.

lbaton is a set of [Agent Skills](https://agentskills.io), a few hooks and a small helper CLI. It
uses [LTS](https://github.com/led-slzr/lts) for git worktrees and a folder of your notes (the
*vault*) for context. It is built for Claude Code first; the skills and the worker notes work in
other agents with fewer automatic parts ([details](docs/other-agents.md)).

## What it removes

Without it, every task starts the same way: create a worktree, open a session, explain the repo
and your preferences again, then get to the actual problem. With it:

```
you:    "Titles with two spaces produce slugs with a double hyphen. Please get it fixed."
head:   reads your notes for that project → quick look at the code → creates worktree fix/slug-double-hyphen
        → writes the brief → opens a worker session there
worker: checks the brief against the code → fixes it with a failing-first test → opens the PR
        → asks you before anything is merged or deployed
```

A later request in the same area ("underscores should become hyphens too") goes to the same
worker, which already has the context.

## Install

Requires [LTS](https://github.com/led-slzr/lts) v3.3+ and, for the full experience, Claude Code.

```sh
curl -fsSL https://raw.githubusercontent.com/led-slzr/lbaton/main/install.sh | bash
```

or inside Claude Code:

```
/plugin marketplace add led-slzr/lbaton
/plugin install lbaton@lbaton
```

Then, in a new session:

```
/lbaton:setup-vault     once: point lbaton at your notes and describe each area of work
/lbaton:head            start a head session and give it work
```

## Skills

| Skill | What it does |
|---|---|
| `/lbaton:head` | Triage each request, then reuse a worker or create one (LTS worktree + brief) and hand over. Also cleans up merged worktrees and their notes. |
| `/lbaton:worker` | Runs in the worktree. Reads the brief, verifies it, then works with you. Starts on its own when the task is clear; plans with you first when it is not. |
| `/lbaton:setup-vault` | Creates or adapts the vault: the `lbaton/` folder and one *field* file per area of work. |
| `/lbaton:critique-vault` | Read-only review of your notes: duplicates, contradictions, gaps, stale notes. Writes only when you ask. |
| `/lbaton:sync-skills` | Links your own skills from `<vault>/lbaton/skills/` into the agent, so you edit them where your notes are. |

Your own skills keep plain names (`acme-deploy`, `create-agendas`); see [the vault guide](docs/vault.md#your-own-skills).

## The vault

Your notes stay yours: human-written, organised your way, read-only for lbaton. lbaton adds one
folder and writes only there.

```
~/lbvault/                     your notes (any structure; $LBVAULT overrides the path)
└── lbaton/
    ├── config.md              settings
    ├── fields/<field>.md      one per area of work: LTS workspace, repos, notes to read first, rules
    ├── workers/<repo>--<branch>.md    one per worker: brief, findings, inbox, log
    ├── workers/archive/       finished workers, kept as context for future ones
    ├── skills/<name>/SKILL.md your own skills
    └── head.md                generated list of current workers
```

The notes are a head start, not the truth: workers are told to check every claim against the code
and the running system, and to write down what they verified. See [docs/vault.md](docs/vault.md).

## Staying in control

- **One head.** A lock stops a second head session from creating duplicate workers.
- **Workers ask before shipping.** In head and worker sessions a hook stops merges to protected
  branches, deploys, migrations and SQL clients, and asks you. Add your own patterns per field.
  Other sessions are not affected.
- **Autonomy per worker.** Head starts a worker in `auto` mode when the task is clear and in `plan`
  mode when it is vague or risky. You can switch at any time.
- **Your notes are protected.** Edits to the vault outside `lbaton/` need your confirmation.
- **Nothing is hidden.** Every worker's brief, findings and log are plain Markdown in your vault.

## The helper

The plugin ships `lbaton`, a dependency-free shell script the skills call so that notes, the lock
and links always have the same shape. You can use it yourself:

```sh
lbaton workers                      # what each worker covers
lbaton worker show <name>           # its full note
lbaton worker launch <name>         # open or resume its session through LTS
lbaton head status
lbaton gate-check "git push origin main"
lbaton help
```

## Development

```sh
bash tests/run.sh                   # helper tests, in a temporary vault
claude plugin validate .            # manifests
claude --plugin-dir ./plugin        # try the plugin without installing it
```

## License

MIT
