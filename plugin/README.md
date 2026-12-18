# lbaton plugin

Pass the baton between AI sessions. A head session triages each request against your own knowledge
base and hands it to a worker session in its own LTS git worktree, with a written brief; workers
that already cover an area are reused. Hooks keep one head at a time, re-identify sessions after a
compaction, and ask you before a head or worker session deploys or changes live data.

Skills: `/lbaton:head`, `/lbaton:worker`, `/lbaton:listen`, `/lbaton:status`, `/lbaton:setup-vault`,
`/lbaton:critique-vault`, `/lbaton:sync-skills`. The `lbaton` helper in `bin/` is on the session's PATH while the plugin is
enabled.

Requires the `lts` CLI v3.3+ on your PATH:

```sh
curl -fsSL https://raw.githubusercontent.com/led-slzr/lts/main/install.sh | bash
```

Install:

```
/plugin install lbaton --marketplace led-slzr/lbaton
```

Start with `/lbaton:setup-vault`, then `/lbaton:head`. Full guide: https://github.com/led-slzr/lbaton
