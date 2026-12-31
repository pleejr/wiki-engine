---
name: mine
description: This skill should be used to look through the vault's own record (memory/ notes, log.md, and the session buffer) for procedures that were repeated often enough to deserve a skill. It reports ranked candidates with dated evidence, compares each with the installed skills, and puts every one to the user as develop, discard, or defer. It recommends and never decides, records the answers as decision notes, and never writes a SKILL.md. A candidate needs three or more dated occurrences over weeks, with stable steps and a varying subject. Triggers: "/mine", "mine the vault for skill candidates", "should this be a skill", "what should I turn into a skill", "have I done this enough times to encode it", "do I keep repeating this procedure", "find the skills hiding in my notes", "catch up on the skills I never wrote". Distinct from `distill` (puts facts into the vault at the end of a session, and never offers this) and from `wiki-context` (loads pages for a task). NOT for writing or fixing a skill, and NOT for something done once: one session is no evidence.
status: active
summary: mine `memory/`, `log.md` and the session buffer for procedures proven to repeat; report ranked skill candidates with dated evidence and record the verdicts, never a SKILL.md.
updated: 2026-12-31
---

# Find the procedures that you keep repeating

A skill is worth writing when a procedure repeats, and one session cannot show that. The vault can: it holds dated notes and a log line for each session. This skill reads them back, and reports candidates with their evidence.

## Where it runs

- **Steps 1 to 5 only read.** A subagent may run them and return the report as text.
- **Steps 6 and 7 need the user and a worktree.** They run in the user's own session, since a subagent usually cannot ask questions. Take the worktree before you start, so that the answers have a safe place:

  ```sh
  WORK="$("${CLAUDE_SKILL_DIR}"/../../bin/vault-worktree.sh ensure)" || echo "not isolated: resolve this before writing"
  ```

- **Read the evidence in the canonical `$WIKI_PATH`, and write the verdicts in `$WORK`.** Git ignores the session buffer, so a worktree has none, and that looks like a quiet month. Never `cd` into `$WORK`. `distill` step 0 has the details.

**First run, or a later one?** Ask the frontmatter, never the text. Notes *about* this skill also contain the tag's name, and would make a vault look mined when it never was.

```sh
grep -l '^type: decision' "$WIKI_PATH"/memory/*.md \
  | xargs grep -lE '^tags:.*(\[|, )skill-candidate(,|\])' 2>/dev/null
```

- **No note:** this is the first run. Read the whole record, from oldest to newest, and expect many candidates. None at all means that the queries are wrong.
- **Some notes:** read them first. Go forward from the newest one, and look again at everything deferred. Expect none or one. Skip what was discarded, unless its count has grown past the one in the note.

The bar is the same both times. **Report every candidate that clears it,** and recommend the few to build first.

## 1. The bar

A candidate clears all three:

- **Three or more occurrences, each with a date,** in `memory/` or `log.md`. The buffer can show a pattern forming, but never justifies a candidate.
- **Spread over weeks.** Three in one day are one piece of work.
- **Stable steps, with a varying subject.** If the steps changed each time, the *problem* repeated, and that calls for a lesson note.

**State the count and the dates for each one.** If you cannot list the evidence, you invented the candidate. Never propose a skill from the current session alone.

## 2. Gather the evidence

Start with the procedures that were recorded as such:

```sh
"${CLAUDE_SKILL_DIR}"/../../bin/procedures.sh --wiki "$WIKI_PATH" --min 3 --span-days 14
```

Then look for clusters in the older notes, and read the notes behind the interesting ones:

```sh
# Which tags do many notes carry?
grep -h '^tags:' "$WIKI_PATH"/memory/*.md | sed 's/^tags: *\[//; s/\]$//' \
  | tr ',' '\n' | sed 's/^ *//; s/ *$//' | sort | uniq -c | sort -rn | head -25

# The notes behind one tag, by the date each was first written. Match the tags line only:
# a short tag such as `ci` is also inside "decision", and inflates every count.
grep -lE '^tags:.*(\[|, )<tag>(,|\])' "$WIKI_PATH"/memory/*.md | xargs grep -H '^created:'

# Notes amended long after they were written: a rule that was learned again.
grep -H '^created:\|^updated:' "$WIKI_PATH"/memory/*.md | paste - - | awk '$2 != $4'

# Procedures that are already written out.
grep -A6 '^\*\*How to apply' "$WIKI_PATH"/memory/*.md

# How often a kind of work reached the log.
find "$WIKI_PATH"/log.md "$WIKI_PATH"/log -name '*.md' -print0 2>/dev/null | xargs -0 grep -inH '<phrase>' | tail -20
```

**Count `created:`, never `updated:`.** Amended notes all move toward today, so every subject would seem to recur this week. `"${CLAUDE_SKILL_DIR}"/../../bin/recall.sh "<phrase>"` can point at more pages to open, but does not replace these queries.

**What candidates look like,** from the most to the least likely:

1. **A loop in the log:** the same steps against different subjects.
2. **Several lessons with one root:** a rule that was learned more than once.
3. **A "How to apply" that is a checklist:** a skill already, filed as a note.
4. **A preference explained in every session.** This often belongs in the vault's `CLAUDE.md`, which always loads. If so, say that.

## 3. Rank

Order them by how often the procedure ran, times what it costs to get it wrong. A `lesson` note about it going wrong is the strongest argument there is.

## 4. Compare with the installed skills

Your session's list of skills shows them all. To read the descriptions in full:

```sh
C="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
{ echo "$C"; jq -r '.plugins[][].installPath' "$C/plugins/installed_plugins.json"; } \
  | while IFS= read -r p; do find -L "$p/skills" -maxdepth 2 -name SKILL.md 2>/dev/null; done \
  | while IFS= read -r f; do grep -Hm1 '^description:' "$f"; done
```

- **Covered already:** drop it, and name the skill.
- **Nearly covered:** propose a section or a trigger phrase there.
- **New:** keep it, and name the neighbors that it must be told apart from.

## 5. Report

One block for each candidate, in order, with nothing before them:

```
<proposed-name>
  Procedure   one sentence: the steps, with the varying subject named
  Evidence    N occurrences — [[note-slug]] (date) · log.md (date) · …
  Cost        what went wrong when it was done ad hoc, if the record says
  Overlap     the nearest installed skill, and why this is not it
  Recommend   develop | discard (<why>) | defer at N — and one line of reasoning
```

End with one line: what you searched, whether it was a first run, and what you found nothing for. Name near misses with their count.

## 6. Ask about each one

**Every candidate that clears the bar goes to the user, the obvious discards too.** Use the interactive question tool, with three answers:

- **Develop:** a skill for writing skills takes it from here.
- **Discard:** never propose it again. **Ask for the reason in one line,** since the reason is what the record is for.
- **Defer:** keep it, with its count.

**If the tool takes only a few questions at a time, ask in rounds.** Never drop the rest without saying so. Expect to be wrong about some: the evidence shows that something repeats, not that a skill is the right form for it.

## 7. Record the answers

**Write no `SKILL.md`.** Write one `type: decision` note for each answer in `$WORK`, tagged `skill-candidate`, with a line in `index.md`:

- **Discarded:** the user's reason, and the count. Without it, the next run finds the candidate again.
- **Developed:** the notes that it was built from.
- **Deferred:** the count, which later shows whether anything changed.

Commit them, and land them from outside the worktree with the script that `distill` step 4 describes. It follows the route that the vault declares, and retires the worktree:

```sh
"${CLAUDE_SKILL_DIR}"/../../bin/distill-finish.sh --work "$WORK"
```

A run that records nothing leaves the vault as if it had never been mined.

## Rules

- In-session and on demand; never from a lifecycle hook (engine `CLAUDE.md`, Hard safety rule).
- **Never invoke `distill`, and never let it invoke this.**
- Recommend, and leave each decision to the user.
