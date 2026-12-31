---
name: propose
description: This skill should be used to send a wiki-engine improvement or DEFECT from the vault where it was found to the engine's own queue, and to take one in at the other end. On the vault side it strips every private name, scans the text with engine-proposal.sh, and submits it as a file in the engine's proposals/ folder by pull request. It is never a local edit to the installed engine, which the next update discards, and never a page in the vault. On the engine side it reproduces first, reviews the design, and records the outcome with its reason. It also answers whether a proposal shipped. Triggers: "propose this upstream", "this should live in the engine", "I found a bug in the engine", "report this defect upstream", "should I fix this in the engine", "intake this proposal", "did my proposal ship", "check my outbox against the engine", "engine-proposal". Distinct from `export` (moves a page to another vault), from `distill` (records something in this vault), and from `drain` (works through the whole engine queue). NOT for a decision or lesson that belongs to this vault, and NOT for a defect in another plugin.
status: active
summary: "genericize + boundary-scrub a consumer vault's engine improvement OR defect report into a self-contained, scan-verified handoff block for the engine-dev vault (creates no consumer node); on the engine-dev end, reproduce/design-review before building."
updated: 2026-12-31
---

# Send an engine idea or defect upstream

A vault that only uses the engine is where its bugs are met, and the one place that cannot fix them: the next plugin update discards a local edit. So write the idea or the defect up without anything private, check it with the scan, and submit it to the engine's `proposals/` queue. **Nothing is written in the vault.** Steps 1 to 5 are the vault's side, and step 6 is the engine's.

**You need** `$WIKI_PATH`, the vault on this machine. Steps 4 and 5 also need a git checkout of the engine, and the installed plugin is not one. If the plugin runs from a clone, that clone is used. Otherwise run `git clone https://github.com/pleejr/wiki-engine <dir>` once, and set `ENGINE_REPO=<dir>`.

## 1. Collect it

One idea in each proposal: what should change, why, and what made it come up now. The private details go into the next step, and never into the text.

## 2. Remove everything private

**The engine repository is public.** This step is yours, and the scan only backs it up.

- **Remove names:** the vault, organizations, repositories, users, emails, machines, and absolute paths. Put placeholders in their place, such as `<consumer vault>` or `<a repo page>`.
- **State the problem so that it is true for any vault.** If it makes sense only with a private detail, describe the case more generally.
- **Leave secrets out altogether,** even as an example.

## 3. Write the text

The engine session sees nothing but this text. **Keep the slug for good:** it names the resulting project, and it is the only way to ask about it later.

### An improvement

```
HANDOFF — engine improvement proposal
slug: <stable-kebab-slug>
boundary: generic (engine-domain; contains no consumer-private context)

Title: <one line>

Problem: <generic problem statement — true for any consumer vault>

Motivating use case (generic): <scrubbed scenario>

Proposed shape: <skill / bin tool / convention; how it behaves>

Alternatives considered: <options + why rejected>

Acceptance criteria:
  - <testable outcome>
  - <boundary/scan criterion>

Instruction to engine-dev: create the project in the engine-dev vault, build it,
ship it in the engine so consumer vaults receive it on their next update.
```

### A defect

- **Confirm that it is still there in the release you run,** and name that release. Unrelated work may have fixed it.
- **Keep what you OBSERVED apart from what you PROPOSE.** The first is evidence. The second is a guess, and can be wrong when the bug is real.
- **Then read your own Expected against your own suggested fix, before you send it.** Ask: *if engine-dev did exactly what I suggested, would I get exactly what I wrote under Expected?* If not, say which of the two you would keep. When another tool gave you your Expected, name what that tool does to earn its output, not the output itself.
- **Say how it fails.** This sets the urgency, not adjectives:
  - **fail-closed:** it refuses, and nothing is lost. Rarely urgent.
  - **fail-open:** it goes on and *looks* right. Severe, because nothing shows it.
  - **data-loss:** it destroys or overwrites work. Report it at once, and say how you kept the evidence.
- **List what you have ruled out.** It saves work, and often holds the clue.
- **Clean the evidence too, and keep the steps runnable.** Error output and paths carry the most names. Replace the same path with the same placeholder everywhere, and list what you replaced. Never drop a detail without saying so.

Examples of the second and third rules going wrong are in [`references/defect-report.md`](references/defect-report.md).

```
HANDOFF — engine defect report
slug: <stable-kebab-slug>
boundary: generic (engine-domain; contains no consumer-private context)

Title: <one line naming the DEFECT, not the fix>

Engine version: <the release this machine runs>
Still live at that release: <how you confirmed — a bug can be fixed incidentally and stay open>

Observed: <what happened, with scrubbed evidence>
Expected: <what should have happened, and why you believe that>
  If you copied this from another tool's output, name what that tool DOES that
  lets it say this — and check that the fix below can actually produce it.

Reproduction (generic):
  1. <step>
  2. <step>
  -> <output, redacted where noted>

Failure shape: fail-closed | fail-open | data-loss

Already ruled out: <dead ends, so engine-dev need not walk them again>

Suggested fix (HOLD LOOSELY — may be wrong): <optional; omit rather than guess>

Redactions: <what was replaced, and with what, so nothing looks accidentally missing>

Instruction to engine-dev: reproduce first, then decide the shape. Treat the
suggested fix as a hypothesis, not a specification.
```

## 4. Scan it, and submit it

```bash
"${CLAUDE_SKILL_DIR}"/../../bin/engine-proposal.sh scan --vault "$WIKI_PATH" --file <draft.md>
```

It looks for the vault's own names, the git user and email, home paths, emails, a `boundary:` that is not generic, and secrets. **Revise and scan again until it says `scan clean`.** It finds only what it can work out, so read the text once more yourself.

```bash
"${CLAUDE_SKILL_DIR}"/../../bin/engine-proposal.sh submit --vault "$WIKI_PATH" --slug <slug> --file <draft.md>
```

`submit` scans again, prepares a branch on this machine, and prints the exact text that will become public. **Read it before the next command.** The scan cannot judge whether a sentence gives something private away.

```bash
"${CLAUDE_SKILL_DIR}"/../../bin/engine-proposal.sh push --vault "$WIKI_PATH" --slug <slug>
```

**`push` cannot be undone.** It pushes the branch to the public repository, and opens the pull request. So push only the text that you have just read. Without write access it stops before anything is published, and the user then forks the repository and opens the pull request by hand. No flag skips the scan. The old `stash` command is retired.

Then stop. Write no page about it in the vault, and do not run `distill` for it.

## 5. Ask what became of it

```bash
"${CLAUDE_SKILL_DIR}"/../../bin/engine-proposal.sh status --vault "$WIKI_PATH" [--slug <slug>]
```

| It says | Meaning |
|---|---|
| shipped, or merged | in the release that it names, or waiting for one |
| rejected, or partially accepted | with the reason |
| open | received. Do not send it again |
| unknown | it never arrived. Send it again |

Without `--slug` it knows only what this machine sent. It reads `origin/main` in the engine checkout, and prints how far it looked: run `git fetch` there first. **Never answer "did it ship" from a search of the commit log,** and never keep a status by hand.

## 6. Take one in, in the engine repository

```bash
bin/engine-proposal.sh queue          # open proposals, oldest first
bin/engine-proposal.sh queue --all    # also the resolved ones
```

Merging the proposal's pull request records its arrival.

**For a defect, reproduce it at `HEAD` before you design anything.**

- **If it is gone,** find the commit that fixed it, pin that with a regression test, and close the proposal with both.
- **Judge the suggested fix by the observation.** If it cannot produce the stated Expected, the Expected wins. That is a technical reason to do something else, so put it in `reason:`.
- **An acceptance criterion is a claim too.** Try to disprove it before you build for it.
- A small and obvious fix needs no design review. Fix it, with a test that fails first.

**Review the design first** when the change touches a file format, something that is kept on disk, a safety gate, or a default. Text, an added document, or one line needs none. The method and the checklist are in [`references/intake.md`](references/intake.md).

**Record the outcome in the proposal's own frontmatter:**

```
outcome: accepted | partially-accepted | rejected | alias
reason:  "<required for rejected / partially-accepted>"
alias:   <canonical slug, for alias>
```

```bash
bin/gen-proposals-ledger.sh           # builds PROPOSALS.md from the queue
```

- **Never edit `PROPOSALS.md` by hand.** `lint-proposals.sh` fails when it differs from the queue. Whether something shipped comes from the git tags, not from `outcome:`.
- **Never rename a slug.** If you must, add a file for the incoming slug with `outcome: alias`.

**Then build it.** Open a project page under the slug, with the findings that you accepted and rejected in Key decisions. **Put `Proposal: <slug>` on a line of its own in the commit, or in the pull request's description if it is squashed.** `status` and the lint read that line anywhere, except in a code block or a quoted example. Review the diff before you push if the change touches something kept on disk, a safety gate, or a default.

## Rules

- **It goes one way.** The idea was never a page in the vault, so nothing has to be deleted there.
- **The design review belongs at the engine's end.** The vault's side has the scan.
- In-session and on demand; never from a lifecycle hook (engine `CLAUDE.md`, Hard safety rule).
