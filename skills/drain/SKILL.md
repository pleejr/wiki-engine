---
name: drain
description: This skill should be used in the engine repository to work through ALL outstanding wiki-engine work until nothing is left: every open proposal, several defect reports at once, and every open pull request. It takes each one through the whole loop: take in the report, reproduce it, fix the whole class of defect, prove the test, ship, release, adopt it in the vault, and check again what the release made stale. It runs without asking, and stops only for a breaking change, for work that would be lost for good, for a gate that would have to be weakened, for a matter of taste, or for anything outside the engine and its vault. Triggers: "/drain", "drain the queue", "work the queue until it's empty", "intake everything outstanding", "keep going until there's nothing left", "take in all the open proposals", "fix, release, and adopt all of these reports". Distinct from `propose` (files ONE report, or takes in ONE; two or more, or "everything", belong here), from `release` (cuts one release), and from `verify` and `update` (single passes that this loop calls). NOT for the backlog of a vault or of another project.
status: active
summary: the engine-dev outer loop — intake, fix the class, ship, release, adopt, re-verify, repeat until nothing is outstanding.
updated: 2026-12-31
---

# Work through the engine queue until it is empty

This is the outer loop of engine work. It holds the list, takes each item all the way to *released and adopted*, and interrupts only for a decision that the code cannot settle.

**Run it** in the engine repository, with `gh` signed in and `main` clean. `$WIKI_PATH` names a vault that uses the engine, since a release is not finished until a vault has it.

## 1. Build the list

The loop is not done while any of these shows something:

```sh
bin/engine-proposal.sh queue              # waiting for intake, and waiting for a merge
gh pr list --state open                   # also those from weeks ago
gh run list --branch main --limit 3       # is main green?
bin/lint-docs.sh && bin/lint-proposals.sh
"${CLAUDE_SKILL_DIR}"/../../bin/doctor.sh         # is the vault behind the latest tag?
"${CLAUDE_SKILL_DIR}"/../../bin/verify-status.sh  # pages that a release made stale
"${CLAUDE_SKILL_DIR}"/../../bin/upkeep.sh next    # the vault's own queue
```

**An old pull request is work too.** Read its diff, which may hold a better answer than what shipped since. Read its closing comment before you call it abandoned: a squash under another branch closes it just as a rejection does.

## 2. Take one item to the end, then the next

1. **Reproduce it at `HEAD`.** If it is gone, find the commit that fixed it, and pin that with a regression test.
2. **Separate what was seen from what was proposed.** The report can be right about the bug and wrong about the fix.
3. **Look for siblings before you design.** Search for the same pattern in the other tools, and fix the class, not the instance.
4. **Write the test so that it fails first.** `prove-the-test-can-fail` has the method. Test the property, not the shape of your own fix, or a better one will fail it later.
5. **Update the docs, the counts, and the vault's repo page in the same round.** Drift left behind comes back as the next defect.
6. **Ship it** with `release`.
7. **Adopt it in the vault** with `update`, in a session worktree. Commit the new pin, and check the pages that went stale.

## 3. Decide these yourself, and write down why

- **The release level,** by the CHANGELOG's own rules.
- **The shape of the fix,** even against the reporter's suggestion, if there is a technical reason. Put it in the proposal's `reason:`, so that it travels back. Taste is not a technical reason.
- **The outcome:** `accepted`, `partially-accepted`, or `rejected`, the last two with a reason.
- **Whether a finding is worth filing** (step 5).
- **Cleanup that can be undone:** branches whose pull requests merged, stale local refs, and finished worktrees.

## 4. Stop and ask for these

- **A breaking change,** or a migration that someone has to run by hand.
- **Destroying work that has no other copy:** an unmerged branch without a pull request, a force-push over someone's commits, or a rewrite of published history.
- **A gate that would have to be weakened to pass.** Never widen a guard to land your own change.
- **A matter of taste:** wording that the user reads every day, a default about how they like to work, or a scope that can be read in two ways.
- **Anything outside the engine and its vault,** such as another repository, a remote system, or anything that costs money.

A proposal that arrives meanwhile is new work, and no reason to stop. Finish the item in hand first.

## 5. Before you file a finding of your own

- **Reproduce it, and find the mechanism.** A symptom is not a defect yet.
- **Check when it was true.** A hook or another session may have resolved it since.
- **Read what GitHub already says:** closing comments, merged pull requests, and the CHANGELOG.
- **Fix it now if it is small and you are in that code.** File it if it needs a design of its own. Say which you chose.

## 6. Mistakes to avoid

- **Measure before you change anything.** Rebuilding an index or running a tool again destroys the "before" number.
- **Check that a fixture is what you think.** If output is missing, run the same fixture with the mechanism turned off. If its subject is time, make it old: a file made a second ago cannot show a wrong date.
- **`cmd | grep -q` under `set -o pipefail` can fail at random.** Capture the output first.
- **Stage each path by name,** never with `git add -A`.
- **`verified:` speaks for the whole page at that sha.** Never move it further than you read.
- **A tool that updates itself runs its old code until it hands over.** Say which copy acted.

## 7. Done is a reading, not a feeling

The loop ends when every command in step 1 comes back clean. **Show their output:** queue empty, no open pull request, `main` green, checks passing, vault on the latest tag, `verify-status` clean, and `upkeep` empty. Then say what shipped in which version, what was declined and why, and what is left, with whose decision it is.

## Rules

- In-session and started by a person; never from a lifecycle hook (engine `CLAUDE.md`, Hard safety rule). It merges, tags, and releases.
- **One item at a time, to completion.**
- The scripts find and record the work. Whether it is *correct* is for you to judge.
