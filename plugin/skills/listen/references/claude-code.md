# Claude Code specifics for listen

**The timer.** Start it with the `/loop` skill: invoke the `loop` skill with the arguments
`<away_tick_minutes>m /lbaton:listen tick` (for example `15m /lbaton:listen tick`). It runs in this
session and stops when the session ends. On stop, cancel it: with CronList and CronDelete when the
loop is a cron job, or by telling `/loop` to stop. If the `loop` skill is not available, use
CronCreate directly with the same prompt.

**Stay running.** The timer runs only while this session is open and the Mac is awake.
`lbaton away start` keeps the Mac from idle sleep until the end time (`caffeinate`), but closing the
lid still sleeps it. Tell the user once: leave the lid open, or the Mac on power with the display
allowed to sleep.

**Context.** Each tick adds to this conversation. Keep ticks to a few lines; the state is in the
vault (`away.md`, `intake/`, the worker notes), so a compaction loses nothing. After a compaction,
run `lbaton away status` before anything else.

**Worker sessions.** Workers open in new terminal tabs through LTS as usual. A repo folder that was
never opened in Claude Code shows the folder-trust prompt and waits there until the user comes
back: note it in the report.

**Approvals.** A gated command in a worker waits for the user at its prompt. Head cannot and must
not approve it; SendMessage cannot answer a permission prompt.
