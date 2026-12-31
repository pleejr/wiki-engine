---
name: distill
description: This skill should be used to wrap up a session, when work is finished or paused, or when a fact, a decision, or a lesson has emerged that should be kept. It records in the vault what the session made durable (the project's Current state and Next steps, and preference, decision, and lesson notes in memory/), then runs distill-finish.sh, which lints, lands the work by the route that the vault declares, and retires the session worktree. It ends with SAFE TO CLOSE, or NOT SAFE TO CLOSE with every outstanding item: running shells or subagents, open pull requests, unpushed branches, and leftover worktrees. Triggers: "/distill", "wrap up", "wrap up this session", "I'm done for now", "is this session safe to close", "can I close this session", "record this decision in the vault", "save this lesson", "update the project page before I stop". Distinct from `mine` (reads old notes back out to find skills, and is never offered here), from `ingest` (a repo's page), and from `propose` (sends an engine idea upstream). In-session and on demand, never from a lifecycle hook. NOT for a summary to send to someone.
status: active
summary: "end-of-session: record project state and durable notes, run distill-finish.sh, then say SAFE TO CLOSE or what is still owed. Never offers the mining pass."
updated: 2026-12-31
---

# Record what lasts, then say whether the session can close

You need `$WIKI_PATH`. The judgement is yours. Every mechanical step is in `distill-finish.sh`.

## 0. Isolate

```sh
WORK="$("${CLAUDE_SKILL_DIR}"/../../bin/vault-worktree.sh ensure)"
```

- **Check the exit status.** Anything but 0 means that you are not isolated: resolve that first. Read stderr too, the only place that reports a stale base.
- **Edit and commit in `$WORK` by absolute path and with `git -C "$WORK"`.** Never `cd` into it: step 4 deletes it, and a shell left there refuses its next command.
- **Stage each path by name,** never with `git add -A`.

## 0.5 Choose the light path or the full one

Say which one you take, and why.

- **Light:** every change to the vault is a new reading of a fact it already records (a date, a status, a count, or a "read at" time), **and** the session had no change of scope, wrong assumption, repeat of a recorded mistake, or choice made for a reason.
  - Step 1 only corrects each stale line in place, with its date.
  - Step 2 is one line that names each class you checked (scope change, wrong assumption, recurrence, and decision), with `none` for each. "No notes" is a claim, and this line is its evidence.
  - Skip step 3.
  - If nothing is stale and nothing was produced, say `nothing to distill` and commit nothing. Step 4 then reports `nothing new to land`.
- **Full:** everything else.

Any doubt picks full. Steps 0, 4 and 5 run on both paths, since they carry the safety.

## 1. The project page, if a project is active

In `projects/<slug>.md`, **overwrite** Current state, update Next steps, and **append** to Key decisions when one was made. Keep `status:` (`active`, `paused`, or `done`) and the one-line `summary:` right, since the index is built from them.

## 2. The notes

- **Keep what will still matter in a month.** Write few notes, and make them specific. In `memory/`, each is a `preference` (how the user works), a `decision` (the path chosen, and why), or a `lesson` (a rule learned the hard way).
- **Each note has** two or more `[[wikilinks]]`, `created:`, `updated:`, and a line in `index.md`. A note that it replaces gets `status: superseded` and `superseded_by:`.
- **A note about a procedure that was carried out** gets `procedure: <verb>-<object>`. Reuse a key from `"${CLAUDE_SKILL_DIR}"/../../bin/procedures.sh` when the steps match, so that they can be counted.
- **Sources:** this conversation, and the capture buffer `raw/sessions/` in the canonical `$WIKI_PATH`. Git ignores the buffer, so `$WORK` does not have it.

## 3. A log line, only if no other skill logged this work

If `drain`, `update`, `verify`, or `ingest` did not log it already, append one line to `log.md`: `- **YYYY-MM-DD (tag)** — …`, with links to the notes.

## 4. Commit, then finish

Commit in `$WORK`. Then, from anywhere outside it:

```sh
"${CLAUDE_SKILL_DIR}"/../../bin/distill-finish.sh --work "$WORK" --repo <each other repository that this session changed>
```

- It lints, lands the branch, rebuilds recall, ages out old months of the capture buffer, and retires the worktree. A direct vault integrates and pushes; a pull-request vault pushes the branch and opens its pull request, and never integrates.
- **It stops at uncommitted work.** Commit it, and run the script again.
- **It refuses (exit 2) when the vault declares no route.** Ask the user whether `.wiki-gates.conf` should say `publish = direct` or `publish = pr`. **Never guess.**
- It prints `VAULT DONE`, or `VAULT OUTSTANDING` with the command that clears each item, and `REVIEW` lines about the other repositories.
- If it prints `your shell is inside the retired worktree`, run the `cd` that it names before anything else.

## 5. Say whether the session can close

The verdict is yours, from three sources.

**The `VAULT` line.**

**The `REVIEW` lines.** Judge only this session's own branches, pull requests, worktrees, and edits. A peer's work is `info`: report it, and never clear it.

- **Handed off,** and so not outstanding, when all three hold: it is pushed; the next action belongs to someone other than the user and this session; and a lasting record names that wait, such as a ticket or the project page.
- **Outstanding** in every other case. If only the record is missing, the way to clear the item is to write it.

**What still runs.** Run `"${CLAUDE_SKILL_DIR}"/../../bin/session-processes.sh`. It lists each process under this session as `shell`, `work`, `orphan`, or `harness`, and ends with an `AUDIT` line. Judge everything but `harness`:

- **Expected, bounded, and still useful:** outstanding. It dies with the session, so wait for it or stop it.
- **Orphaned, endless, or finished with its purpose:** stop it with `kill <pid>`, and say what you stopped and why. If that is not this session's call, report it as outstanding.
- **Subagents, monitors, and scheduled wakeups are never in this list.** Look in your task list.

Uncommitted edits, unpushed branches, and the vault's own open pull request are always outstanding.

**End with exactly one of these:**

- `SAFE TO CLOSE — distilled <n> note(s); <project>; nothing outstanding; audit examined <m> process(es).`
  - For items handed off, append `; handed off: <item> (<where recorded>)`.
  - On the light path, write `light distill: <k> line(s) corrected; ruled out: scope, assumption, recurrence, decision` in place of `distilled <n> note(s)`, so that a wrong choice of path can be seen.
- `NOT SAFE TO CLOSE — <k> outstanding:`, then one line for each item with the command that clears it, and the number from the `AUDIT` line.

`<m>` is the number in the `AUDIT` line after you stopped anything. If the audit could not run (exit 2), say so in the verdict, and give no number.

## Rules

- In-session and started by the user; never from a lifecycle hook (engine `CLAUDE.md`, Hard safety rule).
- Never offer or start the `mine` pass. The user runs it.
- **Touch only this session's worktree, branches, and pull requests,** never a peer's.
- `boundary:` is what the vault declares. No secrets. Commit under the vault's git identity.
