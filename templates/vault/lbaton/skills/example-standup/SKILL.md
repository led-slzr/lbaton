---
name: example-standup
description: Draft a short standup update from what changed since yesterday. Use when the user asks for a standup, a daily update, or "what did I do yesterday".
---

# Standup update

1. Collect what changed since the last working day: merged and open pull requests (`gh pr list
   --author @me --state all --limit 20`), commits on the current branch, and the Log sections of
   active worker notes (`lbaton workers`).
2. Write three short parts: **Done**, **Doing**, **Blocked**. One line per item, in plain words a
   teammate outside the project would follow. Leave out a part that has nothing in it.
3. Show the draft and ask whether to adjust it. Do not post it anywhere unless asked.
