# Claude Code specifics for the head

**Session id.** `${CLAUDE_SESSION_ID}` in the skill text is replaced with this session's id. In
agents that do not substitute it, `lbaton head lock` generates an id; reuse the one it prints.

**Messaging a running worker.** Workers are named after their note (for example
`api--fix-login`). Use the ListAgents tool (or `/peers`) to see whether that session is running on
this machine, then SendMessage to that name with one or two plain sentences, for example:
"Head here: your Inbox has a new request about the signup form. Read it in your worker note."
Messages are plain text: a slash command in a message does not run, and a message can never approve
a permission prompt. If the worker is not listed, it is closed; `lbaton worker launch <name>
--nudge` reopens it with a first message that points it at the Inbox.

**Reading Slack.** The Slack connector's `slack_list_todos` (status `pending`, sorted by
`date_created`, newest first, limit 50) returns the user's to-dos: title, `ID`, `Created`, source
channel and message ts, and a link. Stop paging once `Created` is older than `slack_since`. For a
saved message, `slack_read_thread` with that channel and ts gives the whole conversation (if it is
not a thread, the message alone is the request). `slack_read_user_profile` with no user gives the
user's own id for `slack_me`. Mentions of the user since a time:
`slack_search_public_and_private` with `<@slack_me> after:<date>`, and their DMs the same way.
If the Slack tools are missing or ask for sign-in, say so in one line and carry on without Slack.

**Triage in a subagent.** Use the Explore agent for code reading during triage and keep only its
conclusion. Ask it for the four triage answers, not for file contents.

**Background create.** `lts create` can take a while when it installs dependencies. Run it as a
background Bash command and write the brief while it runs.

**Staying fresh.** Head compacts early on purpose: start it with `claude --autocompact 150k
/lbaton:head` (or an alias for that). At that size Claude Code compacts the conversation, a
PreCompact hook asks for a minimal summary because the state is in the vault, and the SessionStart
hook below reloads head. The `/lbaton:listen` timer survives a compaction; it would not survive a
`/clear`. Nothing can run `/clear` automatically.

**After a compaction or /clear.** A SessionStart hook re-identifies this session as head and tells
you to reload the index. The lock follows the session across `/clear`.

**What launch runs.** First open:
`lts open <id> --ai --ai-args "--session-id <uuid> -n <name> --permission-mode <auto|plan> /lbaton:worker"`.
Later opens resume with `--resume <uuid>`, saved on the worktree as `AI_CLI_ARGS` (LTS 3.3+). The
templates are `ai_first_args` and `ai_resume_args` in `<vault>/lbaton/config.md`.
