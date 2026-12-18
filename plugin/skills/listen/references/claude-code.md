# Claude Code specifics for listen

**The timer.** Start it with the `/loop` skill: invoke the `loop` skill with the arguments
`<tick_minutes>m /lbaton:listen tick` (for example `15m /lbaton:listen tick`). One timer serves
both modes; switching between watch and away does not need a new one. It runs in this
session and stops when the session ends. On stop, cancel it: with CronList and CronDelete when the
loop is a cron job, or by telling `/loop` to stop. If the `loop` skill is not available, use
CronCreate directly with the same prompt.

**While the user is talking to head.** A tick that comes due during a turn waits until the turn
ends, then runs between the user's messages. Keep ticks quiet so the conversation stays the
user's: silent when nothing is new.

**Notifications.** In watch mode, when new items are offered, the PushNotification tool (if
available) can send a one-line notice, such as "2 new Slack to-dos for head", so the user sees it
from another tab. Send at most one per tick, and none in away mode (the user is asleep).

**Stay running.** The timer runs only while this session is open and the Mac is awake.
`lbaton away start` keeps the Mac from idle sleep until the end time (`caffeinate`), but closing the
lid still sleeps it. Tell the user once: leave the lid open, or the Mac on power with the display
allowed to sleep.

**Context.** Each tick adds to this conversation. Keep ticks to a few lines; the state is in the
vault (`away.md`, `intake/`, the worker notes), so a compaction loses nothing. After a compaction,
run `lbaton watch status` before anything else.

**Worker sessions.** Workers open in new terminal tabs through LTS as usual. A repo folder that was
never opened in Claude Code shows the folder-trust prompt and waits there until the user comes
back: note it in the report.

**Approvals.** A gated command in a worker waits for the user at its prompt. Head cannot and must
not approve it; SendMessage cannot answer a permission prompt.
