---
name: status
description: Show what lbaton is doing right now - which head session is active, every worker with its scope and worktree state, the user's own hand-made worktrees, and which workers look finished. Read-only; safe in any session. Use when the user invokes /lbaton:status or asks what workers exist, what is open, or what can be cleaned up.
---

# lbaton status

A read-only overview. This skill never changes anything and does not take the head lock, so it is
safe to run in any session, including a worker.

```sh
lbaton status
```

Show the result to the user, lightly tidied, and add only what helps them act:

- **Workers marked as cleanup candidates** (merged, or the worktree is gone): say that
  `/lbaton:head` can clean them up, which removes the worktrees after a dry run and archives the
  notes. Do not do it from here.
- **A stale head lock**: the head session it names has been idle for a long time; the next
  `/lbaton:head` can take over.
- **The user's own worktrees**: list them as they are. They are not workers; `/lbaton:worker` run
  inside one turns it into a worker.

If the user asks about one worker in detail, read its note (`lbaton worker show <name>`) and
summarise the Brief, Findings and open Inbox items.

If `lbaton status` exits with code 3, there is no lbaton vault yet: say so and point to
`/lbaton:setup-vault`.
