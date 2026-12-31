---
name: prove-the-test-can-fail
description: This skill should be used to prove, by running it, that a check, gate, lint rule, CI step, or test really FAILS when the thing it watches is broken. It breaks the subject and never the assertion, wants a red that names the right thing, restores by explicit path, and wants green again. Then it feeds the check a near miss, something that only resembles the subject, because a check can catch an obvious break and still accept a coincidence. It reports the output of both runs, and refuses to start on uncommitted work, which restoring would destroy. Triggers: "prove this test can fail", "did this go red first", "red before green", "is this gate actually checking anything", "make sure this check works", "this check has never failed", "verify the fixture took", or right after writing a new gate or assertion. Distinct from `drain` (has this as one step of its loop), from a review that only reads (such as a `scrutinize` skill), and from auditing a verdict that already came back: here there is no verdict yet, and the check has never failed. NOT for a check that fails already, NOT for doubting a pass that exists, and NOT for writing the check.
status: active
summary: run a new check against a deliberately broken subject and a near-miss, proving it goes red for the right reason and rejects the coincidence.
updated: 2026-12-31
---

# Prove that a check can fail

A check that has never failed is only known to be quiet, and a broken check is quiet too. So break the thing it watches, on purpose, and look at the output.

It runs in a git repository, against a check that passes now. It changes files and puts them back.

## 0. Refuse unless the tree is clean

```sh
git status --porcelain
```

**Any output means stop.** Restoring with `git checkout -- <path>` also discards uncommitted work in that file, without asking. Let the user choose: commit or stash first, or pick a check whose subject has no uncommitted work near it. **Never stash for them.**

If the subject is not in git, copy it to a scratch folder and restore from there, and say so. **Never change what you cannot put back.**

## 1. Say what the check asserts

In one sentence: *which property of which subject does it enforce?* If you cannot write that sentence, the check probably enforces something else than its name says. Report that, and stop.

Keep the **subject** (what is checked) apart from the **check** (the code that checks).

## 2. Break the subject, never the check

Removing an assertion proves only that you removed it. Produce the real violation that the check was written for, in as few files as you can. **Write down the exact paths before you touch them.**

## 3. Run it, and want a real red

All three must hold:

- **The change took effect.** Read the file back. A change that was never applied gives a green that means nothing.
- **The exit status is not 0.** "No output" is not a failure: a step that never ran looks the same as one that passed.
- **The message names the subject that you broke.** A missing path, or an error in another step, is a red for the wrong reason.

**If the check stays green, you found a real defect.** Restore (step 4), report it, and stop. Never adjust the break until something goes red.

## 4. Restore, and want green

```sh
git checkout -- <the paths you wrote down>
git status --porcelain    # empty again
```

If the break created a file, remove that file by its path. Never use `git checkout .`, `git clean`, `git add -A`, or a bare `git stash pop`. Then run the check again, and it must pass. A check that stays red is stuck, not working.

**If the tree is not clean afterwards, say so at once, name the paths, and stop.**

## 5. Try a near miss

A loose match (a bare name, a prefix, or part of a word) catches the obvious break, and also accepts what only resembles the subject. Steps 2 to 4 never show that. So supply something that is close, but wrong. **The check must reject it.**

| The check | Supply | What slipped through before |
|---|---|---|
| looks for a name | a longer word that contains it | "drainable" counted as documentation for `drain` |
| matches a tag or a key | one with the same start | `skill-candidates-meta` matched `skill-candidate` |
| counts | an item that is no member | `ci` matched "de**ci**sion": 112 notes in place of 9 |
| reads a version or a time | one that never changes | a constant passed as a version |

Restore as in step 4.

## 6. Report the evidence

```
check      <name / command>
asserts    <the sentence from step 1>
broke      <subject + paths mutated>
RED        exit <n> — <the line naming the subject>
restored   clean tree confirmed
GREEN      exit 0
near-miss  <what was supplied> — <rejected | ACCEPTED, which is a defect>
verdict    <what the runs show>
```

The two exit statuses and the red message are the evidence. **A green with no red before it is unproven,** so never report it as a pass.
