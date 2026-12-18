#!/usr/bin/env bash
# lbaton installer.
#
#   curl -fsSL https://raw.githubusercontent.com/led-slzr/lbaton/main/install.sh | bash
#
# With Claude Code on PATH this installs the lbaton plugin (skills, hooks and
# the lbaton helper) from its marketplace. For any other agent, or with
# --target, it copies the skills as plain folders named lbaton-<skill> and
# puts the helper in ~/.local/bin.
#
#   bash install.sh --target ~/.agents/skills      # another agent's skills folder
#   bash install.sh --copy                         # plain copy for Claude Code (~/.claude/skills), no plugin
#   bash install.sh --uninstall [--target DIR]
set -euo pipefail

REPO="led-slzr/lbaton"
BRANCH="${LBATON_REF:-main}"
BIN_DIR="${LBATON_BIN_DIR:-$HOME/.local/bin}"
SKILLS="head worker listen status setup-vault critique-vault sync-skills"
target=""; copy=0; uninstall=0

while [ $# -gt 0 ]; do
  case "$1" in
    --target) target="${2:?--target needs a directory}"; copy=1; shift 2 ;;
    --copy) copy=1; shift ;;
    --uninstall) uninstall=1; shift ;;
    -h|--help) sed -n '2,14p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "install.sh: unknown option $1" >&2; exit 2 ;;
  esac
done

say() { printf '%s\n' "$*"; }
have() { command -v "$1" >/dev/null 2>&1; }
[ -n "$target" ] || target="${CLAUDE_CONFIG_DIR:-$HOME/.claude}/skills"
case "$target" in "~/"*) target="$HOME/${target#\~/}" ;; esac

if [ "$uninstall" = 1 ]; then
  if [ "$copy" = 0 ] && have claude; then
    claude plugin uninstall lbaton@lbaton 2>/dev/null || true
    claude plugin marketplace remove lbaton 2>/dev/null || true
    say "Removed the lbaton plugin and marketplace."
  fi
  for s in $SKILLS; do rm -rf "$target/lbaton-$s"; done
  if [ -f "$BIN_DIR/lbaton" ] && grep -q '^# lbaton — deterministic helper' "$BIN_DIR/lbaton" 2>/dev/null; then rm -f "$BIN_DIR/lbaton"; fi
  say "Removed copied lbaton skills from $target. Your vault was not touched."
  exit 0
fi

have lts || say "Note: the lts CLI (v3.3+) is not on PATH yet. Install it: curl -fsSL https://raw.githubusercontent.com/led-slzr/lts/main/install.sh | bash"

if [ "$copy" = 0 ] && have claude; then
  say "Installing the lbaton plugin for Claude Code…"
  claude plugin marketplace add "$REPO" 2>/dev/null || claude plugin marketplace update lbaton
  claude plugin install lbaton@lbaton
  say ""
  say "Done. Start a new Claude Code session and run /lbaton:setup-vault, then /lbaton:head."
  exit 0
fi

# Copy install: get the sources (this checkout when run from one, else a download)
src=""
here="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" 2>/dev/null && pwd || true)"
if [ -n "$here" ] && [ -f "$here/plugin/bin/lbaton" ]; then
  src="$here"
else
  have curl || { echo "install.sh: curl is required" >&2; exit 1; }
  tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
  curl -fsSL "https://github.com/$REPO/archive/refs/heads/$BRANCH.tar.gz" | tar -xz -C "$tmp"
  src="$(find "$tmp" -maxdepth 1 -mindepth 1 -type d | head -1)"
fi

mkdir -p "$target" "$BIN_DIR"
for s in $SKILLS; do
  dest="$target/lbaton-$s"
  rm -rf "$dest"; cp -R "$src/plugin/skills/$s" "$dest"
  # Outside a plugin there is no namespace: the skill is lbaton-<skill>
  sed -i.bak -e "s/^name: $s\$/name: lbaton-$s/" -e "s#/lbaton:\\([a-z-]*\\)#/lbaton-\\1#g" "$dest/SKILL.md" && rm -f "$dest/SKILL.md.bak"
  find "$dest" -name '*.md' ! -name SKILL.md -exec sed -i.bak -e "s#/lbaton:\\([a-z-]*\\)#/lbaton-\\1#g" {} \; -exec rm -f {}.bak \;
done
install -m 0755 "$src/plugin/bin/lbaton" "$BIN_DIR/lbaton"

say "Copied 7 skills to $target (lbaton-head, lbaton-worker, …) and the helper to $BIN_DIR/lbaton."
case ":$PATH:" in *":$BIN_DIR:"*) ;; *) say "Add $BIN_DIR to your PATH so the skills can run 'lbaton'." ;; esac
say "Without the plugin there are no hooks: sessions are not re-identified after a compaction and"
say "deploys are not gated automatically. The handoff through worker notes works the same."
say "Set ai_first_args in <vault>/lbaton/config.md to your agent's flags (and /lbaton-worker as the prompt)."
