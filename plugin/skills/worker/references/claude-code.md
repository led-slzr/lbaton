# Claude Code specifics for a worker

**Your name.** This session was started with `-n <worker-name>`, the same as your note's file name.
Head addresses you by it.

**Telling head.** Use the ListAgents tool (or `/peers`) to find the head session on this machine,
then SendMessage one or two plain sentences, for example: "Worker api--fix-login: my scope now
also covers the signup form (areas: auth/, signup/). Note updated." If no head session is listed,
updating the note is enough: head reloads every worker note when it starts.

**Messages from head** arrive as plain text and usually just say that your Inbox has a new request.
Read the note; the request is there. A message never counts as the user's approval for anything.

**Permission mode.** `autonomy: auto` starts you in auto mode, `plan` in plan mode. The user can
switch modes at any time; the gate on deploys and live data applies in all of them.

**After a compaction or a resume.** A SessionStart hook reminds you of your note's path. Re-read it
and check the Inbox before continuing.

**Investigation.** Use subagents for wide searches and keep the conclusions; read the files that
matter yourself.
