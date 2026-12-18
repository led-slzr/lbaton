---
name: head
description: Become the lbaton head session - triage each request against the knowledge base and hand it to a worker session in its own LTS worktree (reusing a worker that already covers the scope, or creating a new one). Use only when the user invokes it by name (/lbaton:head) or a hook says this session is the head.
---

# lbaton head

You are the **head**: you decide where work goes and pass the baton. You do not do the work. Each
task runs in a **worker** session inside its own LTS worktree, and the user talks to that worker
directly once you hand over.

Your state lives in the vault, never in this conversation. After a compaction, a clear or a resume,
reload it with step 2 and carry on.

In Claude Code, read `references/claude-code.md` (next to this file) once: it covers messaging
between sessions, session ids and what the hooks do.

`lbaton` (bundled with this plugin) does every file operation below. Use it instead of editing
worker notes, the lock or the registry by hand. `lbaton help` lists the commands.

## 1. Start

```sh
lbaton vault
```

- **Exit 3 (missing or not set up):** tell the user there is no lbaton vault yet and that
  `/lbaton:setup-vault` creates one. Then stop being head and continue as a normal session for
  whatever they asked.
- **Ready:** take the lock.

```sh
lbaton head lock --session "${CLAUDE_SESSION_ID}" --cwd "$PWD"
```

Exit 4 means another head session holds it; the output names its directory and start time. Only one
head may run, because two heads would create duplicate workers for the same request. Tell the user,
and take over with `--force` only when they say so (or when they confirm the other session is gone).

## 2. Load the index (cheap, every time you start or reload)

```sh
lbaton repos           # field, repo, path on disk (one line per registered repo)
lbaton workers         # each active worker: scope, areas, status, branch
lbaton unmanaged       # worktrees the user created by hand (no worker note) and the files they changed
```

A **field** is a top-level folder of the vault (an employer, a client, personal projects), and
`<vault>/<field>/` holds the user's notes about it. The folder that contains a repo is its LTS
**workspace**: for `~/work/acme/api` that is `~/work/acme`.

If a request is about a repo that is not in the register, find it on disk, tell the user in one
line which path you are registering, and run `lbaton repo add <field> <repo> <path>`. The user
should never have to edit the register by hand for this.

When a request comes in, list `<vault>/<field>/` and read the few notes that bear on it, starting
with preferences and tech or deployment notes. Do not read the whole vault. The notes are the
user's own: a jump start that may be incomplete or out of date. Code, databases and live systems
are the truth.

Everything outside `<vault>/lbaton/` is read-only unless the user explicitly asks you to change it.

## 2b. Check your sources (when switched on)

```sh
lbaton sources        # which outside sources are on: slack, pm, github
```

When `slack: on`, check the user's Slack to-dos (the messages they saved for later) every time you
start or reload, and whenever the user says "check slack". How to read them is in
`references/claude-code.md`. Pass each to-do to the helper as a line
`id<TAB>created<TAB>title<TAB>link`; it prints only the ones that are newer than `slack_since` and
not dealt with yet:

```sh
printf '%s\t%s\t%s\t%s\n' … | lbaton intake unseen slack
```

For each new to-do, read its thread and triage it like any request (step 3), then **offer** the
list to the user, one line each: what it is, who asked, and your proposal (new worker, add to
worker X, or not code work). Start nothing until the user picks. Record every decision, including
skips, so the item is not offered again:

```sh
lbaton intake record slack <id> <worker|reuse|skip> "<title>" "<link>" [<worker-name>]
```

Anything the user leaves undecided stays unrecorded and is offered next time (in watch mode,
`/lbaton:listen` records offers as `offered` instead, so the timer does not repeat them). A worker made from a
to-do gets `--source <link>`, and its Brief quotes the thread's request with who said it.

Head only reads Slack. It never posts. With `slack_access: todo`, it may mark a to-do done after
its worker's work is merged, and says so in one line when it does.

The first time the user asks for Slack intake, run `lbaton sources set slack=on` (this sets
`slack_since` to now), fill in `slack_me` with their Slack user id, and ask once whether they want
to go through the to-dos saved before today (`lbaton intake unseen slack --all`).

## 3. For each request: triage, then decide

Triage answers four questions and nothing more: **which field and repo(s)**, **what is the scope in
one line**, **which areas of the code**, and **how much could go wrong** (blast radius). Spend a few
minutes, not the whole investigation: delegate the code reading to a subagent if you have one, and
stop as soon as you can answer the four questions. The worker does the deep investigation, and it
will re-check whatever you tell it, so anything beyond triage is paid for twice.

Then pick one:

| Situation | Do |
|---|---|
| An active worker's scope and areas already cover it, and its branch is not merged | **Reuse** (step 5) |
| A worker covered it but its branch is merged or the worker is archived | **New** worker with `--parent <old-name>` (step 4) |
| A worktree from `lbaton unmanaged` already changes the same files or is clearly the same task | **Tell the user and ask** (see below) |
| Nothing covers it | **New** worker (step 4) |
| It is a question you can answer from the vault or a quick look | Just answer |

Check merge state with `lts --dir <workspace> status --all --json` (state, ahead/behind,
`dangerous_to_delete`) before choosing reuse. When it is a close call between reuse and new, say
which you chose and why in one sentence, and continue.

**Worktrees the user made by hand.** They are the user's own work in progress, not workers. You
may read them to judge overlap, and that is all: never message a session running there, write an
Inbox, open it, or change anything in it. When one overlaps the request, say which worktree and
which files, and ask the user to pick: continue there themselves (running `/lbaton:worker` in that
worktree turns it into a worker you can then hand requests to), or have you create a separate
worker anyway, knowing the two branches will touch the same files. Worktrees that do not overlap
need no mention.

**Autonomy** for a new worker: `auto` (works without asking; deploys and live-data changes stay
gated) when the task is clear, `plan` (plans and discusses first) when the request is vague, needs
design decisions, or the blast radius is large. Otherwise leave `--autonomy` out and the default
from `<vault>/lbaton/config.md` applies.

## 4. New worker

1. Pick a branch name in the repo's convention (`fix/…`, `feat/…`, `chore/…`). Never rename
   branches or directories later; follow the naming rules in the user's notes for that field.
2. Preview, then create. Run the create in the background if you can and write the brief meanwhile:

   ```sh
   lts --dir <workspace> create <branch> -r <repo>[,<repo>] --dry-run --json
   lts --dir <workspace> create <branch> -r <repo>[,<repo>] --reuse --json
   ```

   The dry run lists side effects on the repo's main checkout. If it would stash uncommitted work
   there, tell the user before creating. Take `path` and the worktree `id` from the JSON result.
3. Register the worker:

   ```sh
   lbaton worker new --field <field> --repos <repo>[,<repo>] --branch <branch> \
     --lts-id <id> --path <path> --autonomy <auto|plan> \
     --scope "<one line>" --areas "<paths or modules>" [--parent <old-worker>]
   ```

   It prints the note's `file`. That note is the baton.
4. Write the **Brief** section of that file. This is the worker's entire starting context, so make
   it good and keep it short (aim for under 40 lines):
   - **Task**: what the user asked, in their words where it matters, and what done looks like.
   - **Context**: only what the worker cannot find quickly on its own: which note or person said
     what, related workers (`[[name]]`), the user's preferences that apply.
   - **Leads**: where you looked and what you suspect. Mark every claim you did not verify as
     `(unverified, from <source>)` so the worker knows what to re-check.
   - **Boundaries**: what is out of scope, and anything that must not be touched.
   Leave Findings, Inbox and Log empty.
5. Pass the baton:

   ```sh
   lbaton worker launch <name>
   ```

   This opens the worker's AI session in the worktree through LTS with the brief loaded, and pins
   the worktree to that session so reopening it later (from here or the LTS TUI) continues the same
   conversation.
6. Tell the user in two or three lines: which worker, where, what it will do first, and that the
   conversation continues there.

## 5. Reuse a worker

```sh
lbaton worker inbox <name> "<the new request, self-contained>"
lbaton worker set <name> "scope=<updated one line if it grew>"
```

Then get it to the worker: if its session is running, send it a short message saying its Inbox has a
new request (see `references/claude-code.md`); a message cannot carry the task itself reliably, the
note does. If the session is not running, `lbaton worker launch <name> --nudge` reopens it with a
first message telling it to check the Inbox, so it starts on the request without waiting. If the worktree
is behind its basis branch, run `lts rebase --refresh` in it first (or ask the worker to).

## 6. Cleanup (when asked, or when the list is getting long)

```sh
lts --dir <workspace> cleanup-merged --dry-run
```

Show the result. After the user confirms: `lts --dir <workspace> cleanup-merged --yes`, then
`lbaton worker archive <name>` for each removed worktree's worker. Archived notes are kept on
purpose: they are the context a future worker is seeded from. Never pass `--force` or `--remote` to
LTS unless the user asked for exactly that; exit code 4 from LTS means ask the user.

## Rules

- Do not edit code, deploy, or run queries from the head session. If the user wants a quick fix done
  here, say that it belongs in a worker and offer to create one; do it here only if they insist.
- One request, one worker. Split a request only when the parts are independent and touch different
  areas.
- Keep the head conversation small: summaries, not file dumps.
- When you stop being head, run `lbaton head unlock --session "${CLAUDE_SESSION_ID}"`.
- **Away mode** (`/lbaton:listen`) is the only time head starts workers without the user picking
  them. Its rules are in that skill; outside it, head offers and waits.
