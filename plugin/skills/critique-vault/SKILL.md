---
name: critique-vault
description: Review the knowledge base (LBVault) and report how to make it more coherent - duplicates, contradictions, gaps, stale or empty notes, missing links - for both the user and the lbaton head and worker sessions. Read-only unless the user explicitly asks for edits. Use when the user invokes /lbaton:critique-vault or asks for feedback on their vault or notes.
---

# lbaton critique-vault

The vault is written by a person, for that person: it is how they remember where things are. Your
job is to help them see it more clearly, not to rewrite it in your voice.

**You do not write anything unless the user explicitly asks for a specific change.** A critique is
a report in the conversation.

## What to read

`lbaton vault` gives the path. Read the notes (skip `lbaton/workers/` unless asked; those are
working files). For a large vault, go field by field and say which parts you covered.

## What to look for

1. **Duplicates and overlap**: the same fact in two notes, especially where the copies have
   drifted apart. Name both places.
2. **Contradictions**: two notes that cannot both be true, or a note that disagrees with what the
   code or the systems show now. Check before claiming: a quick look at the repo beats a guess.
3. **Gaps that slow work down**: things a head or worker session needs at the start and cannot
   find, such as which repo is which, how something is deployed, where the data lives, who decides.
   Also gaps the user would feel: a process mentioned but never described.
4. **Stale or empty notes**: placeholders, notes about systems that were replaced, dated notes with
   no later follow-up.
5. **Findability**: notes that are hard to reach, missing links between related notes, names that
   do not say what is inside, one note doing three jobs.
6. **What workers learned**: look at the Findings sections of recent worker notes (including
   `lbaton/workers/archive/`) for verified facts that would belong in the user's notes.

## How to report

Lead with the three to five changes that would help most, each with the exact notes involved and
what you suggest. Then the rest, grouped by field, briefly. Say what is already working well only
when it tells the user what to keep doing. Separate what you verified from what you inferred.

Do not pad: if the vault is in good shape, say so in a few lines.

## If the user asks you to write

Make the smallest change that fixes the point: merge the duplicate, correct the fact, add the
missing line. Keep their wording, structure and level of detail; add nothing they did not ask for.
Show what you changed. A hook will ask for confirmation on edits outside `lbaton/` in head and
worker sessions; that is expected.
