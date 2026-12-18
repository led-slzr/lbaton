# lbaton

**Pass the baton between AI sessions.** A *head* session takes your request, checks your own
knowledge base for context, and hands the task to a *worker* session in its own git worktree, with
a written brief. If a worker already covers that part of the code, head reuses it instead of
starting from zero. You talk to the worker; head stays small.

lbaton is a set of [Agent Skills](https://agentskills.io) plus a few hooks. It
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
/lbaton:setup-vault     once: point lbaton at your notes and tell it where your repos are
/lbaton:head            start a head session and give it work
```

## Skills

| Skill | What it does |
|---|---|
| `/lbaton:head` | Triage each request, then reuse a worker or create one (LTS worktree + brief) and hand over. Also cleans up merged worktrees and their notes. |
| `/lbaton:worker` | Runs in the worktree. Reads the brief, verifies it, then works with you. Starts on its own when the task is clear; plans with you first when it is not. |
| `/lbaton:setup-vault` | Creates or adapts the vault: the `lbaton/` folder and a register of where each repo is on disk. |
| `/lbaton:listen` | A head tool that checks your sources on a timer. Watch mode (while you work) only offers new items between your messages; `away` mode (while you sleep or are out) starts workers for clear work by itself within limits, and reports when you are back. |
| `/lbaton:status` | Read-only overview from any session: the head, every worker with its scope and worktree state, your own worktrees, and what looks finished. |
| `/lbaton:critique-vault` | Read-only review of your notes: duplicates, contradictions, gaps, stale notes. Writes only when you ask. |
| `/lbaton:sync-skills` | Links your own skills from `<vault>/lbaton/skills/` into the agent, so you edit them where your notes are. |

Your own skills keep plain names (`acme-deploy`, `create-agendas`); see [the vault guide](docs/vault.md#your-own-skills).

## The vault

Your notes stay yours: human-written, organised your way, read-only for lbaton. lbaton adds one
folder and writes only there.

```
~/lbvault/                     your notes; each top-level folder is a field (an area of work)
├── acme/ …                    written by you, read by lbaton
└── lbaton/
    ├── repos.md               where each repo is on disk: repo_<field>_<repo>: <path>
    ├── config.md              settings
    ├── sources.md             outside sources head reads (Slack to-dos) and what it may do there
    ├── intake/<source>.md     every item head has dealt with, so each is offered once
    ├── away.md                report of the last away period
    ├── workers/<repo>--<branch>.md    one per worker: brief, findings, inbox, log
    ├── workers/archive/       finished workers, kept as context for future ones
    ├── skills/<name>/SKILL.md your own skills
    └── head.md                generated list of current workers
```

The notes are a head start, not the truth: workers are told to check every claim against the code
and the running system, and to write down what they verified. See [docs/vault.md](docs/vault.md).

## Slack and away mode

Switch Slack on (ask head, or `lbaton sources set slack=on`) and head reads your Slack **to-dos**,
the messages you save for later. Each time head starts, it lists the to-dos it has not seen yet
with a proposal for each, and starts nothing until you pick. Only to-dos saved after you switched
Slack on count, unless you ask head to go through the older ones. Head never posts in Slack.

While you work, `/lbaton:listen` in the head session checks every 15 minutes and offers new to-dos
in that conversation as they arrive; you keep talking to head as usual, and nothing starts until you
pick. When you leave, `/lbaton:listen away` (or `away until 07:30`) lets head act on its own:

- your own to-dos with a clear code task get a worker that works and opens a **draft** pull request;
- vague tasks, and anything touching production data, money or deploys, get a worker that only
  investigates and writes a plan;
- messages from other people that mention you can start an investigation, never code changes;
- at most three new workers per away period, and nothing is merged, deployed, posted or approved.

When you are back, `/lbaton:listen back` gives the report and returns to watching: what was started, what each worker is
waiting on, and what was skipped. The Mac has to stay awake (lid open) for the timer to run.

## Staying in control

- **Your manual worktrees stay yours.** Head sees worktrees you created by hand and warns you when
  a request overlaps one, but never touches them. Run `/lbaton:worker` inside one to make it a worker.
- **One head.** A lock stops a second head session from creating duplicate workers.
- **Workers ask before shipping.** In head and worker sessions a hook stops merges to protected
  branches, deploys, migrations and SQL clients, and asks you. Add your own patterns in the config.
  Other sessions are not affected.
- **Autonomy per worker.** Head starts a worker in `auto` mode when the task is clear and in `plan`
  mode when it is vague or risky. You can switch at any time.
- **Your notes are protected.** Edits to the vault outside `lbaton/` need your confirmation.
- **Nothing is hidden.** Every worker's brief, findings and log are plain Markdown in your vault.

## How it is built

Everything you interact with is a skill or a Markdown file in your vault. The plugin also bundles
a small shell script, `lbaton`, that the skills and hooks call for the mechanical parts (creating
a worker note, the one-head lock, linking skills, checking a command against the gate), so those
happen the same way every time. You never need to run it yourself.

## Development

```sh
bash tests/run.sh                   # helper tests, in a temporary vault
claude plugin validate .            # manifests
claude --plugin-dir ./plugin        # try the plugin without installing it
```

## License

MIT
