# Using lbaton outside Claude Code

The skills are plain [Agent Skills](https://agentskills.io): a folder with a `SKILL.md` that uses
only the portable `name` and `description` fields. The worker notes are plain files, and the
bundled `lbaton` script the skills call is plain shell. Those parts work anywhere.

```sh
bash install.sh --target <your agent's skills folder>
```

This copies the skills as `lbaton-head`, `lbaton-worker` and so on (there is no plugin namespace
outside Claude Code) and installs the helper to `~/.local/bin/lbaton`.

## What you lose without the plugin

| Part | Claude Code plugin | Other agents |
|---|---|---|
| Head triage, worker notes, reuse, cleanup | yes | yes |
| Opening a worker through LTS with the brief loaded | yes | yes, once `ai_first_args` matches your agent |
| Reopening a worktree resumes the same conversation | yes | if your agent can resume a session by id |
| Head and worker re-identified after a compaction | hook | re-run the skill |
| Deploy and live-data gate | hook | the skill's written rule only |
| Protection of your own notes | hook | the skill's written rule only |
| Messaging a running worker | built in | the Inbox in the worker note; reopen the worker |

## Launch arguments

`lbaton worker launch` asks LTS to start your AI CLI (`AI_CLI_COMMAND` in LTS) with extra
arguments from `<vault>/lbaton/config.md`:

```
ai_first_args: --session-id {session} -n {name} --permission-mode {mode} /lbaton:worker
ai_resume_args: --resume {session} --permission-mode {mode}
```

Replace them with your agent's equivalents. `{session}` is a UUID lbaton generates per worker,
`{name}` is the worker's name, `{mode}` is `auto` or `plan`. The last word of `ai_first_args` is
the initial prompt; outside the plugin that is `/lbaton-worker`. If your agent cannot resume by
id, set `ai_resume_args` to whatever continues the latest session in the folder.
