# Reviewing a proposal before you build it

`SKILL.md` step 6 has the commands and the hard rules. Use this review when the change touches a file format, something that is kept on disk, a safety gate, or a default.

## Read a report as four separate claims

They arrive in one voice, so trust in one carries over to the others. Check each by itself:

| Part | What it is | How it fails |
|---|---|---|
| **Observation** | what they saw | usually right, since they met it |
| **Mechanism** | why they think it happens | a guess, made where they stopped looking |
| **Expected** | the behavior that they want | the most reliable part, and the least read |
| **Acceptance criteria** | what "done" means | often a prescription in neutral words |

- **The symptom may not be the defect.** Reproduce it, then find the mechanism. Only then is the shape of the fix a design question.
- **Try to disprove each acceptance criterion.** "X would happen without Y" can be checked. One such criterion was simply false, and building for it would have added a mechanism to guarantee what already held. **Something that already holds gets a regression test, not machinery.** Write down that you rejected the criterion and why, or the next reader will take the gap for an oversight.
- **If the fix cannot produce the Expected, the Expected wins,** and the design question is settled.
- **An alternative that the reporter declined is still open to you.** They declined it without seeing the internals.

A different shape needs a technical reason, never a cosmetic one. Record it in `reason:`, so that it travels back.

## The design review

If your session lists a skill for critical review, such as `scrutinize`, use it. The engine depends on none. Otherwise go through this list. Each line is a gap that a real proposal had:

- **The receiver:** what must the other end know that the proposal never names, such as an identity, an order, or the size of the whole?
- **Repeats, wrong order, and partial arrival:** can a step run twice? Does running it again make something good worse? A repair that harms on a retry is worse than the fault.
- **Damage to the new data itself:** if the added field is broken or missing, does the gate still refuse?
- **What is already in flight:** what happens to files made by the last version?
- **Evidence:** does it support the proposed axis? A failure caused by total size is not fixed by a limit for each item.
- **Defaults:** what does the default do afterwards, and does the way out keep the old behavior?
- **Criteria that nobody can check** as they are written.

## The diff review, before you push

The design review and its criteria come from the design, so neither can see a defect outside it, and nor can tests written from them. In one case the design was sound and every criterion passed, while the code moved a cache during a mere *probe* for a library that was not there. Only reading the diff shows that.

- **Use the host's diff review,** such as `/code-review`. A design review on a plain diff gives you remarks about architecture where you need a look at each line.
- **Run it** when the change touches something kept on disk, a safety gate, or a default, or has effects on files or the network. Skip it for docs, comments, and skill text.
- **Put its findings in the project's Key decisions,** the rejected ones too.

## Why the place of the `Proposal:` line does not matter

It once had to be in the last paragraph. GitHub adds a footer to a squashed commit, so the line stopped being last, and the lint failed after the merge, when only rewriting history could fix it. Now the literal line counts wherever it stands.
