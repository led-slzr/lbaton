#!/usr/bin/env bash
# Tests for plugin/bin/lbaton. Everything runs against a temporary vault and
# a temporary skills directory; nothing outside the temp dir is touched.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
B="$HERE/../plugin/bin/lbaton"
T=$(mktemp -d "${TMPDIR:-/tmp}/lbaton-test.XXXXXX")
T=$(cd "$T" && pwd -P)
trap 'rm -rf "$T"' EXIT
export LBVAULT="$T/vault" LBATON_SKILLS_DIR="$T/agent-skills" CLAUDE_CONFIG_DIR="$T/claude"
L="$LBVAULT/lbaton"
pass=0; fail=0

ok()   { pass=$((pass + 1)); }
bad()  { fail=$((fail + 1)); printf 'FAIL: %s\n' "$1"; [ -n "${2:-}" ] && printf '      %s\n' "$2"; }
is()   { if [ "$2" = "$3" ]; then ok; else bad "$1" "got [$2] want [$3]"; fi; }
has()  { case "$2" in *"$3"*) ok ;; *) bad "$1" "[$2] does not contain [$3]" ;; esac; }
hasnt(){ case "$2" in *"$3"*) bad "$1" "[$2] contains [$3]" ;; *) ok ;; esac; }
code() { local want="$1" name="$2"; shift 2; "$@" >/dev/null 2>&1; is "$name (exit code)" "$?" "$want"; }

# ---- vault ----
code 3 "vault missing" "$B" vault
code 3 "workers without vault" "$B" workers
mkdir -p "$LBVAULT"
has "vault not set up" "$("$B" vault)" "state: not-set-up"
"$B" init >/dev/null
has "init makes the vault ready (repos are registered as they come up)" "$("$B" vault)" "state: ready"
is "no repos yet" "$("$B" repos)" ""
is "init creates an empty register" "$(cat "$L/repos.md")" "---
---"
mkdir -p "$T/ws/api" "$T/ws/web" "$T/ws/my_repo"
has "repo add" "$("$B" repo add work api "$T/ws/api")" "repo_work_api: $T/ws/api"
"$B" repo add work web "$T/ws/web" >/dev/null
"$B" repo add work my_repo "$T/ws/my_repo" >/dev/null
code 3 "repo add missing folder" "$B" repo add work nope "$T/ws/nope"
code 2 "repo add field with underscore" "$B" repo add my_work api "$T/ws/api"
code 2 "repo add missing args" "$B" repo add work
has "vault ready" "$("$B" vault)" "state: ready"
has "vault counts repos" "$("$B" vault)" "repos: 3"
has "repos lists field, repo, path" "$("$B" repos)" "work	api	$T/ws/api"
has "repo names may contain underscores" "$("$B" repos)" "work	my_repo	$T/ws/my_repo"
is "register holds only repo lines" "$(grep -vc '^repo_\|^---$' "$L/repos.md")" "0"
"$B" repo add work api "$T/ws/web" >/dev/null
is "repo add again updates in place" "$(grep -c '^repo_work_api:' "$L/repos.md")" "1"
"$B" repo add work api "$T/ws/api" >/dev/null
"$B" repo remove work my_repo >/dev/null
hasnt "repo remove" "$("$B" repos)" "my_repo"
code 3 "repo remove unknown" "$B" repo remove work nope
has "config defaults written" "$(cat "$L/config.md")" "default_autonomy: auto"

# ---- workers ----
is "no workers" "$("$B" workers)" "(no workers)"
is "no workers json" "$("$B" workers --json)" "[]"
mkdir -p "$T/ws/api-lts/fix-login/src"
out=$("$B" worker new --field work --repos api --branch fix/login --lts-id api-lts/fix-login \
  --path "$T/ws/api-lts/fix-login" --scope 'Login fails for "quoted" emails' --areas auth)
has "worker new prints name" "$out" "name=api--fix-login"
has "worker new prints session" "$out" "session_id="
has "worker gets the default autonomy" "$out" "autonomy=auto"
W="$L/workers/api--fix-login.md"
[ -f "$W" ] && ok || bad "worker file created"
has "worker has sections" "$(cat "$W")" "## Inbox"
is "worker status new" "$(grep '^status:' "$W")" "status: new"
code 7 "worker new twice" "$B" worker new --field work --repos api --branch fix/login --path "$T/x" --scope s
code 3 "worker new unknown field" "$B" worker new --field nope --repos api --branch a --path "$T/x" --scope s
code 3 "worker new unregistered repo" "$B" worker new --field work --repos api,ghost --branch a --path "$T/x" --scope s
code 2 "worker new missing args" "$B" worker new --field work
code 2 "worker new bad autonomy" "$B" worker new --field work --repos api --branch b --path "$T/x" --scope s --autonomy yolo
"$B" worker new --field work --repos api,web --branch feat/search --path "$T/ws/api+web-lts/feat-search" --scope "Search page" --autonomy plan >/dev/null
[ -f "$L/workers/api+web--feat-search.md" ] && ok || bad "mono worker name"

is "worker path from subdir" "$("$B" worker path "$T/ws/api-lts/fix-login/src")" "$W"
code 3 "worker path elsewhere" "$B" worker path "$T"
# a sibling whose name starts the same must not match
mkdir -p "$T/ws/api-lts/fix-login-2"
code 3 "worker path prefix sibling" "$B" worker path "$T/ws/api-lts/fix-login-2"

"$B" worker set api--fix-login status=active "scope=Login fails: emails with a + sign" >/dev/null
is "set status" "$(grep '^status:' "$W")" "status: active"
is "set scope with colon" "$(grep '^scope:' "$W")" "scope: Login fails: emails with a + sign"
code 2 "set bad status" "$B" worker set api--fix-login status=whatever
code 2 "set without =" "$B" worker set api--fix-login status
code 3 "set unknown worker" "$B" worker set nope status=idle
"$B" worker set api--fix-login pr=https://example.test/pr/1 >/dev/null
is "set adds a new key" "$(grep '^pr:' "$W")" "pr: https://example.test/pr/1"
is "frontmatter still closes once" "$(grep -c '^---$' "$W")" "2"

"$B" worker inbox api--fix-login "Also check the signup form" >/dev/null
"$B" worker inbox api--fix-login "Second request" >/dev/null
"$B" worker log api--fix-login "Opened PR" >/dev/null
body=$(cat "$W")
has "inbox item" "$body" "— Also check the signup form"
has "log item" "$body" "— Opened PR"
# order: Inbox items stay inside Inbox, before ## Log
inbox_line=$(grep -n 'Second request' "$W" | cut -d: -f1); log_head=$(grep -n '^## Log' "$W" | cut -d: -f1)
[ "$inbox_line" -lt "$log_head" ] && ok || bad "inbox items stay above ## Log"
first=$(grep -n 'Also check' "$W" | cut -d: -f1)
[ "$first" -lt "$inbox_line" ] && ok || bad "inbox keeps order"
is "sections intact" "$(grep -c '^## ' "$W")" "4"

j=$("$B" workers --json)
has "json has both" "$j" '"name":"api+web--feat-search"'
has "json escapes" "$j" '"scope":"Login fails: emails with a + sign"'
if command -v jq >/dev/null 2>&1; then
  is "json parses" "$(printf '%s' "$j" | jq 'length')" "2"
  "$B" worker set api--fix-login 'scope=a "quoted" \ thing' >/dev/null
  is "json escapes quotes" "$("$B" workers --json | jq -r '.[] | select(.name=="api--fix-login") | .scope')" 'a "quoted" \ thing'
fi

# ---- head lock ----
is "lock free" "$("$B" head status)" "free"
has "lock taken" "$("$B" head lock --session A --cwd "$T/ws")" "locked"
has "same session re-locks" "$("$B" head lock --session A)" "locked"
out=$("$B" head lock --session B 2>/dev/null); rc=$?
is "second head refused" "$rc" "4"
has "refusal names the holder" "$out" "session=A"
code 4 "unlock by another session refused" "$B" head unlock --session B
has "force takes over" "$("$B" head lock --session B --force)" "locked"
has "status shows B" "$("$B" head status)" "session=B"
# stale lock can be taken without --force
touch -t 202001010000 "$L/.head.lock"
has "stale flagged" "$("$B" head status)" "stale=yes"
has "stale lock taken over" "$("$B" head lock --session C)" "locked"
has "unsubstituted session id gets a generated one" "$("$B" head lock --session '${CLAUDE_SESSION_ID}' --force)" "session=agent-"
"$B" head unlock --force >/dev/null
is "unlocked" "$("$B" head status)" "free"

# ---- registry ----
"$B" head lock --session A --cwd "$T/ws" >/dev/null
reg=$(cat "$L/head.md")
has "registry lists worker" "$reg" "[[api--fix-login]] — active, work"
has "registry shows head" "$reg" 'Head session: `A`'
"$B" worker archive api+web--feat-search >/dev/null
[ -f "$L/workers/archive/api+web--feat-search.md" ] && ok || bad "archive moved the file"
is "archived status" "$(grep '^status:' "$L/workers/archive/api+web--feat-search.md")" "status: archived"
"$B" registry >/dev/null
hasnt "registry drops archived" "$(cat "$L/head.md")" "feat-search"
hasnt "workers hides archived" "$("$B" workers)" "feat-search"
has "workers --all shows archived" "$("$B" workers --all)" "feat-search"
code 7 "new worker cannot reuse an archived name" "$B" worker new --field work --repos api,web --branch feat/search --path "$T/x" --scope s

# ---- gate ----
gated() { "$B" gate-check "$1" >/dev/null 2>&1; is "gated: $1" "$?" "4"; }
free()  { "$B" gate-check "$1" >/dev/null 2>&1; is "allowed: $1" "$?" "0"; }
gated "gh pr merge 12 --squash"
gated "git push origin main"
gated "git push --force origin feat/x"
gated "git push -f"
gated "git push origin HEAD:production"
gated "railway up"
gated "vercel --prod"
gated "aws --profile p ecs update-service --cluster c --service s"
gated "aws s3 sync ./dist s3://bucket"
gated "terraform apply -auto-approve"
gated "kubectl apply -f k8s/"
gated "psql \"\$DATABASE_URL\" -f fix.sql"
gated "pnpm --filter @acme/backend migrate:pick 812.sql"
gated "npx prisma migrate deploy"
gated "npm publish"
gated "cd app && gh pr merge 3"
free "git push -u origin feat/login"
free "git push"
free "git status && git diff"
free "gh pr create --fill"
free "gh pr view 12"
free "pnpm test"
free "aws --profile p sts get-caller-identity"
free "aws --profile p ecs describe-services --cluster c"
free "aws s3 ls s3://bucket"
free "terraform plan"
free "kubectl get pods"
free "ls migrations/"
free "grep -r immigrate src"
sed -i.bak -e 's|^gate:.*|gate: make +release, ./scripts/ship|' -e 's|^gate_allow:.*|gate_allow: psql .*localhost|' "$L/config.md"; rm -f "$L/config.md.bak"
"$B" gate-check "make release" >/dev/null 2>&1; is "config gate pattern" "$?" "4"
"$B" gate-check "make test" >/dev/null 2>&1; is "config gate leaves others" "$?" "0"
"$B" gate-check "psql -h localhost dev" >/dev/null 2>&1; is "gate_allow exempts" "$?" "0"
"$B" gate-check "psql -h prod.db" >/dev/null 2>&1; is "gate_allow is narrow" "$?" "4"
sed -i.bak -e 's|^gate:.*|gate:|' -e 's|^gate_allow:.*|gate_allow:|' "$L/config.md"; rm -f "$L/config.md.bak"
"$B" gate-check "make release" >/dev/null 2>&1; is "gate pattern removed" "$?" "0"

# ---- gate: scripts a command runs ----
mkdir -p "$T/scr"
printf '#!/bin/sh\naws --profile p ecs execute-command --cluster c --task t --interactive --command "sh -c x"\n' > "$T/scr/run-chunked.sh"
printf 'console.log("hi")\n' > "$T/scr/plain.js"
printf '#!/bin/sh\necho tool runsql.cjs\n' > "$T/scr/runsql.cjs"
has "wrapper script via a variable" "$("$B" gate-check "S=$T/scr; \$S/run-chunked.sh x.ts out execute")" "inside run-chunked.sh"
has "wrapper script via \${VAR}" "$("$B" gate-check "S=$T/scr; bash \${S}/run-chunked.sh")" "inside run-chunked.sh"
has "wrapper script by path" "$("$B" gate-check "$T/scr/run-chunked.sh")" "inside run-chunked.sh"
is "plain script is fine" "$("$B" gate-check "node $T/scr/plain.js")" "ok"
is "missing script is fine" "$("$B" gate-check "node $T/scr/nope.js")" "ok"
sed -i.bak -e 's|^gate:.*|gate: runsql\\.cjs|' -e 's/^gate_allow:.*/gate_allow: ^[^;\&|]*runsql\\.cjs [^;\&|]*--dry-run[^;\&|]*$/' "$L/config.md"; rm -f "$L/config.md.bak"
"$B" gate-check "node $T/scr/runsql.cjs core x.sql" >/dev/null 2>&1; is "config gate on a tool" "$?" "4"
is "gate_allow also skips the script scan" "$("$B" gate-check "node $T/scr/runsql.cjs core x.sql --dry-run")" "ok (gate_allow)"
"$B" gate-check "node $T/scr/runsql.cjs core x.sql --dry-run && gh pr merge 1" >/dev/null 2>&1; is "gate_allow cannot cover a chained command" "$?" "4"
sed -i.bak -e 's|^gate:.*|gate:|' -e 's|^gate_allow:.*|gate_allow:|' "$L/config.md"; rm -f "$L/config.md.bak"
out=$(printf '{"session_id":"zzz","cwd":"%s","tool_name":"Bash","tool_input":{"command":"S=%s; $S/run-chunked.sh"}}' "$T/ws/api-lts/fix-login" "$T/scr" | "$B" hook gate)
has "hook gates a wrapper script" "$out" "inside run-chunked.sh"

# ---- sources, intake, away ----
has "init writes sources.md" "$("$B" sources)" "slack: off"
"$B" sources set slack=maybe >/dev/null 2>&1; is "sources validates values" "$?" "2"
has "switching slack on sets since" "$("$B" sources set slack=on)" "slack_since: 20"
printf 'OLD\t2000-01-01 00:00\told\nN1\t2099-01-01 00:00\tone\nN2\t2099-01-01 00:01\ttwo\n' > "$T/todos"
is "unseen skips items before since" "$("$B" intake unseen slack < "$T/todos" | cut -f1 | tr '\n' ' ')" "N1 N2 "
"$B" intake record slack N1 skip "one" "https://example.com/1" >/dev/null
is "recorded items are not offered again" "$("$B" intake unseen slack < "$T/todos" | cut -f1 | tr '\n' ' ')" "N2 "
is "--all ignores since" "$("$B" intake unseen slack --all < "$T/todos" | cut -f1 | tr '\n' ' ')" "OLD N2 "
"$B" intake record slack N2 maybe "two" >/dev/null 2>&1; is "intake validates decisions" "$?" "2"
"$B" away status >/dev/null 2>&1; is "not away at first" "$?" "3"
"$B" head unlock --force >/dev/null 2>&1
"$B" away start --session aw1 --hours 1 >/dev/null 2>&1; is "away needs the head lock" "$?" "3"
"$B" head lock --session aw1 >/dev/null
"$B" away start --session other --hours 1 >/dev/null 2>&1; is "away only in the head session" "$?" "4"
"$B" away start --session aw1 --hours 30 >/dev/null 2>&1; is "away is capped at 24h" "$?" "2"
has "away starts" "$("$B" away start --session aw1 --hours 1)" "until="
touch -t 202001010000 "$L/.head.lock"; "$B" head lock --session intruder >/dev/null 2>&1; is "an away head lock is never stale" "$?" "4"
out=$("$B" worker new --field work --repos api --branch feat/from-slack --path "$T/ws/api-lts/feat-from-slack" --scope "from slack" --source "https://example.com/2")
has "away worker records its source" "$(cat "$L/workers/api--feat-from-slack.md")" "source: https://example.com/2"
has "away worker is marked" "$(cat "$L/workers/api--feat-from-slack.md")" "opened_while_away: yes"
has "away counts started workers" "$("$B" away status)" "workers_started=1"
"$B" intake record slack N2 worker "two" "https://example.com/2" api--feat-from-slack >/dev/null
has "intake decisions land in the away report" "$(cat "$L/away.md")" "slack: worker → api--feat-from-slack · two"
has "status shows away mode" "$("$B" status)" "Away mode: listening until"
has "away also turns on watch" "$("$B" status)" "Away mode"
"$B" intake record slack W1 offered "offered one" "https://example.com/w1" >/dev/null
"$B" intake record slack W2 offered "offered two" >/dev/null
"$B" intake record slack W2 skip "offered two" >/dev/null
is "pending lists undecided offers only" "$("$B" intake pending slack | grep -o 'id:W[0-9]*' | tr '\n' ' ')" "id:W1 "
printf 'W1\t2099-01-02 00:00\tx\n' | "$B" intake unseen slack | grep -q W1; is "offered items are not offered again" "$?" "1"
"$B" away stop >/dev/null
has "after away, watch continues" "$("$B" watch status)" "watching"
has "status shows watch mode" "$("$B" status)" "Watch mode: checking sources"
"$B" watch stop >/dev/null; "$B" watch status >/dev/null 2>&1; is "watch stops" "$?" "3"
"$B" watch start --session other >/dev/null 2>&1; is "watch only in the head session" "$?" "4"
has "watch starts" "$("$B" watch start --session aw1)" "watching"
has "watch checked returns previous" "$("$B" watch checked)" "previous=20"
"$B" head unlock --session aw1 >/dev/null
"$B" away status >/dev/null 2>&1; is "unlock ends away mode" "$?" "3"
"$B" watch status >/dev/null 2>&1; is "unlock ends watch mode" "$?" "3"
has "normal worker is not marked away" "$("$B" worker new --field work --repos api --branch feat/normal --path "$T/ws/api-lts/feat-normal" --scope n >/dev/null; cat "$L/workers/api--feat-normal.md")" "opened_while_away: no"
"$B" worker archive api--feat-normal >/dev/null 2>&1; "$B" worker archive api--feat-from-slack >/dev/null 2>&1
sed -i.bak -e 's/^slack: on/slack: off/' "$L/sources.md"; rm -f "$L/sources.md.bak"
"$B" head lock --session A --cwd "$T/ws" >/dev/null   # the hook tests below expect head A

# ---- pre-compact ----
out=$(printf '{"session_id":"A","cwd":"%s","trigger":"auto"}' "$T/ws" | "$B" hook pre-compact)
has "head compaction asks for a minimal summary" "$out" "keep the summary minimal"
out=$(printf '{"session_id":"nobody","cwd":"%s","trigger":"auto"}' "/tmp" | "$B" hook pre-compact)
is "other sessions compact normally" "$out" ""

# ---- hooks ----
hook() { printf '%s' "$2" | "$B" hook "$1"; }
WT="$T/ws/api-lts/fix-login"
in_bash() { printf '{"session_id":"%s","cwd":"%s","hook_event_name":"PreToolUse","tool_name":"Bash","tool_input":{"command":"%s","description":"x"}}' "$1" "$2" "$3"; }

is "gate silent outside lbaton sessions" "$(hook gate "$(in_bash zzz "$T" "gh pr merge 1")")" ""
out=$(hook gate "$(in_bash zzz "$WT/src" "gh pr merge 1")")
has "worker gated → ask" "$out" '"permissionDecision":"ask"'
has "gate reason" "$out" "merge a pull request"
is "worker ungated command is silent" "$(hook gate "$(in_bash zzz "$WT" "pnpm test")")" ""
has "head gated" "$(hook gate "$(in_bash A "$T" "railway up")")" '"permissionDecision":"ask"'
# escaped quotes inside the command must not confuse field extraction
out=$(hook gate "$(in_bash zzz "$WT" 'echo \"cwd\":\"/nowhere\" && gh pr merge 1')")
has "escaped quotes in command" "$out" '"permissionDecision":"ask"'
is "command mentioning session_id is not misread" "$(hook gate "$(in_bash zzz "$T" 'echo \"session_id\":\"A\" && railway up')")" ""
out=$(printf '{"session_id":"zzz","cwd":"%s","tool_name":"mcp__db__execute_sql","tool_input":{"query":"select 1"}}' "$WT" | "$B" hook gate)
has "mcp tool gated" "$out" "mcp__db__execute_sql"
sed -i.bak 's/^gate_mode:.*/gate_mode: deny/' "$L/config.md"
has "deny mode" "$(hook gate "$(in_bash zzz "$WT" "gh pr merge 1")")" '"permissionDecision":"deny"'
sed -i.bak 's/^gate_mode:.*/gate_mode: off/' "$L/config.md"
is "off mode" "$(hook gate "$(in_bash zzz "$WT" "gh pr merge 1")")" ""
sed -i.bak 's/^gate_mode:.*/gate_mode: ask/' "$L/config.md"; rm -f "$L/config.md.bak"
# bare git push from a protected branch
git init -q -b main "$WT" 2>/dev/null && has "bare push on main gated" "$(hook gate "$(in_bash zzz "$WT" "git push")")" "protected branch (main)"
git -C "$WT" checkout -q -b fix/login 2>/dev/null && is "bare push on a feature branch allowed" "$(hook gate "$(in_bash zzz "$WT" "git push")")" ""

in_edit() { printf '{"session_id":"%s","cwd":"%s","tool_name":"Edit","tool_input":{"file_path":"%s","old_string":"a","new_string":"b"}}' "$1" "$2" "$3"; }
mkdir -p "$LBVAULT/notes"; echo x > "$LBVAULT/notes/mine.md"
has "vault note edit asks" "$(hook vault-write "$(in_edit zzz "$WT" "$LBVAULT/notes/mine.md")")" '"permissionDecision":"ask"'
is "lbaton/ edit is silent" "$(hook vault-write "$(in_edit zzz "$WT" "$W")")" ""
is "code edit is silent" "$(hook vault-write "$(in_edit zzz "$WT" "$WT/src/a.ts")")" ""
is "vault edit outside lbaton sessions is silent" "$(hook vault-write "$(in_edit zzz "$T" "$LBVAULT/notes/mine.md")")" ""

ss() { printf '{"session_id":"%s","cwd":"%s","hook_event_name":"SessionStart","source":"%s"}' "$1" "$2" "$3"; }
is "session-start silent elsewhere" "$(hook session-start "$(ss zzz "$T" startup)")" ""
has "session-start worker context" "$(hook session-start "$(ss zzz "$WT" resume)")" "$W"
is "head startup is silent" "$(hook session-start "$(ss A "$T/ws" startup)")" ""
has "head compact re-injects" "$(hook session-start "$(ss A "$T/ws" compact)")" "lbaton head session"
if command -v jq >/dev/null 2>&1; then
  hook session-start "$(ss A "$T/ws" compact)" | jq -e '.hookSpecificOutput.additionalContext' >/dev/null && ok || bad "session-start output is valid JSON"
  hook gate "$(in_bash zzz "$WT" "gh pr merge 1")" | jq -e '.hookSpecificOutput.permissionDecisionReason' >/dev/null && ok || bad "gate output is valid JSON"
fi
# /clear: the lock follows the head to its new session id
printf '{"session_id":"A","cwd":"%s","reason":"clear"}' "$T/ws" | "$B" hook session-end
has "clear keeps the lock" "$("$B" head status)" "session=A"
has "clear re-injects for the new id" "$(hook session-start "$(ss A2 "$T/ws" clear)")" "lbaton head session"
has "lock follows the new id" "$("$B" head status)" "session=A2"
printf '{"session_id":"other","cwd":"%s","reason":"logout"}' "$T/ws" | "$B" hook session-end
has "another session ending keeps the lock" "$("$B" head status)" "session=A2"
printf '{"session_id":"A2","cwd":"%s","reason":"logout"}' "$T/ws" | "$B" hook session-end
is "head ending releases the lock" "$("$B" head status)" "free"
has "registry updated on release" "$(cat "$L/head.md")" "Head session: none"

# ---- sync-skills ----
S="$L/skills"; A="$LBATON_SKILLS_DIR"
mk_skill() { mkdir -p "$1/$2"; printf -- '---\nname: %s\ndescription: %s\n---\nbody\n' "${3:-$2}" "test skill" > "$1/$2/SKILL.md"; }
mk_skill "$S" work-deploy
mk_skill "$S" bad-name wrong
mkdir -p "$S/empty"
out=$("$B" sync-skills --dry-run); rc=$?
has "dry-run would link" "$out" "would link: work-deploy"
[ ! -e "$A/work-deploy" ] && ok || bad "dry-run created a link"
is "problems give exit 5" "$rc" "5"
out=$("$B" sync-skills)
has "linked" "$out" "linked: work-deploy"
has "name mismatch skipped" "$out" "skipped: bad-name"
has "no SKILL.md skipped" "$out" "skipped: empty"
[ -L "$A/work-deploy" ] && [ -f "$A/work-deploy/SKILL.md" ] && ok || bad "link resolves"
has "second run is a no-op" "$("$B" sync-skills)" "ok: work-deploy"
rm -rf "$S/bad-name" "$S/empty"
# edits in the vault are visible through the link
echo "edited" >> "$S/work-deploy/SKILL.md"
has "edits flow through" "$(cat "$A/work-deploy/SKILL.md")" "edited"
# conflict: a real folder with the same name
mk_skill "$S" clash; mk_skill "$A" clash
out=$("$B" sync-skills); has "conflict reported" "$out" "conflict: clash"
[ ! -L "$A/clash" ] && ok || bad "conflict must not replace the real folder"
rm -rf "$S/clash" "$A/clash"
# adopt: a real agent skill moves into the vault and is linked back
mk_skill "$A" legacy; echo "script" > "$A/legacy/run.sh"
has "adopt dry-run" "$("$B" sync-skills --adopt legacy --dry-run)" "would adopt"
[ ! -L "$A/legacy" ] && ok || bad "adopt dry-run changed things"
out=$("$B" sync-skills --adopt legacy)
has "adopted" "$out" "adopted: legacy"
[ -L "$A/legacy" ] && [ -f "$S/legacy/run.sh" ] && [ -f "$A/legacy/run.sh" ] && ok || bad "adopt moved and linked"
ls "$L/.backup" | grep -q '^legacy-' && ok || bad "adopt kept a backup"
code 3 "adopt of a link refused" "$B" sync-skills --adopt legacy
code 3 "adopt of nothing refused" "$B" sync-skills --adopt nope
# prune: skill removed from the vault
rm -rf "$S/legacy"
has "pruned" "$("$B" sync-skills)" "pruned: legacy"
[ ! -e "$A/legacy" ] && [ ! -L "$A/legacy" ] && ok || bad "dead link removed"
# links that point elsewhere are never touched
mkdir -p "$T/elsewhere/other"; ln -s "$T/elsewhere/other" "$A/other"
"$B" sync-skills >/dev/null
[ -L "$A/other" ] && ok || bad "foreign link was removed"

# ---- launch (dry-run only; no terminal is opened) ----
if command -v lts >/dev/null 2>&1; then
  "$B" worker set api--fix-login status=new >/dev/null
  out=$("$B" worker launch api--fix-login --dry-run)
  has "launch first open uses the worker skill" "$out" "/lbaton:worker"
  has "launch passes the session id" "$out" "--session-id $(grep '^session_id:' "$W" | cut -d' ' -f2)"
  has "launch passes the mode" "$out" "--permission-mode auto"
  has "launch saves resume args" "$out" "AI_CLI_ARGS = --resume"
  "$B" worker set api--fix-login status=active autonomy=plan >/dev/null
  out=$("$B" worker launch api--fix-login --dry-run)
  has "relaunch resumes" "$out" "resumes with: --resume"
  has "relaunch follows autonomy" "$out" "--permission-mode plan"
  out=$("$B" worker launch api--fix-login --nudge --dry-run)
  has "nudge resumes with a message" "$out" '--permission-mode plan "Head added a request to your Inbox.'
  "$B" worker set api--fix-login status=new >/dev/null
  hasnt "nudge is ignored on first open" "$("$B" worker launch api--fix-login --nudge --dry-run)" "Head added"
fi

# ---- worktrees created by hand: head only sees them; the worker skill adopts them ----
R="$T/ws/api"; git init -q -b main "$R" && echo a > "$R/a.txt" && git -C "$R" add . && git -C "$R" -c user.name=t -c user.email=t@t commit -qm init
mkdir -p "$T/ws/api-lts"; git -C "$R" worktree add -q -b feat/manual "$T/ws/api-lts/feat-manual"
echo b > "$T/ws/api-lts/feat-manual/new.txt"; echo c >> "$T/ws/api-lts/feat-manual/a.txt"
out=$("$B" unmanaged)
has "unmanaged lists the manual worktree" "$out" "work	api	feat/manual	$T/ws/api-lts/feat-manual"
has "unmanaged lists its changed files" "$out" "a.txt, new.txt"
hasnt "unmanaged skips the main checkout" "$out" "	main	"
code 2 "adopt needs a scope" "$B" worker adopt --cwd "$T/ws/api-lts/feat-manual"
code 4 "adopt refuses the main checkout" "$B" worker adopt --cwd "$R" --scope s
code 3 "adopt outside git" "$B" worker adopt --cwd "$T" --scope s
out=$("$B" worker adopt --cwd "$T/ws/api-lts/feat-manual" --scope "Manual feature" --session S1)
has "adopt creates the note" "$out" "name=api--feat-manual"
AW="$L/workers/api--feat-manual.md"
is "adopted worker is active" "$(grep '^status:' "$AW")" "status: active"
is "adopted worker keeps the session" "$(grep '^session_id:' "$AW")" "session_id: S1"
is "adopted worker gets the lts id" "$(grep '^lts_id:' "$AW")" "lts_id: api-lts/feat-manual"
has "adopted worker records areas" "$(grep '^areas:' "$AW")" "new.txt"
has "adopt is logged" "$(cat "$AW")" "adopted: this worktree was created by hand"
has "adopt seeds the brief" "$(sed -n '/^## Brief/,/^## Findings/p' "$AW")" "**Adopted.** The user created this worktree by hand"
is "sections intact after adopt" "$(grep -c '^## ' "$AW")" "4"
code 7 "adopt twice" "$B" worker adopt --cwd "$T/ws/api-lts/feat-manual" --scope s
hasnt "unmanaged drops adopted worktrees" "$("$B" unmanaged)" "feat/manual"
has "registry lists the adopted worker" "$(cat "$L/head.md")" "[[api--feat-manual]]"
st=$("$B" status)
has "status lists workers" "$st" "api--feat-manual  [active, auto]"
has "status shows the head" "$st" "Head:"
has "status has the own-worktrees section" "$st" "Your own worktrees (no worker note):"
before=$(find "$L" -type f -exec cksum {} + | sort); "$B" status >/dev/null; after=$(find "$L" -type f -exec cksum {} + | sort)
is "status changes nothing" "$before" "$after"

code 2 "unknown command" "$B" nope
has "help" "$("$B" help)" "lbaton worker new"

printf '\n%d passed, %d failed\n' "$pass" "$fail"
[ "$fail" = 0 ]
