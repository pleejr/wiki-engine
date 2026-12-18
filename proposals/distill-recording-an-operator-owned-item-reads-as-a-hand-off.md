---
slug: distill-recording-an-operator-owned-item-reads-as-a-hand-off
outcome: open
received: 2026-12-18
---

HANDOFF — engine defect report
slug: distill-recording-an-operator-owned-item-reads-as-a-hand-off
boundary: generic (engine-domain; contains no consumer-private context)

Title: distill step 5's "recording converts it into a hand-off" reads as unconditional, so an item whose next action is the operator's can be recorded and then counted as handed off

Engine version: v3.13.0
Still live at that release: skills/distill/SKILL.md at origin/main b142dd9, step 5, item 2, the Outstanding bullet.

Observed: step 5 defines Handed off as three conditions together (pushed; next action belongs to someone other than the operator or this session; a durable record names the wait). The Outstanding bullet then ends: "An item whose owner is recorded nowhere stays outstanding, and its clearing command is to record it; recording converts it into a hand-off." Read on its own, that sentence says writing a record is enough. A session whose own pull requests wait on the operator's merge or attestation recorded them (in its tracker and the project page's Next steps), and the sentence offers a path to SAFE TO CLOSE that the Handed off definition forbids. A reviewer reading the skill flagged this independently; the session in the motivating case did not write a verdict at all (reported separately as distill-finish-rerun-after-merge-tool-retired-worktree-gives-no-verdict), so this is a latent reading, not the observed cause.
Expected: recording converts an item into a hand-off only when the other two conditions also hold; an item whose next action is the operator's stays outstanding however it is recorded.

Reproduction (generic):
  1. Open a pull request in a non-vault repo; leave it for the operator to merge.
  2. Run distill with --repo <that repo>; REVIEW lists the open pull request.
  3. Record it in the project page's Next steps; read step 5's Outstanding bullet.
  -> the bullet's last clause says the recorded item is now a hand-off.

Failure shape: fail-open (a SAFE TO CLOSE verdict over work the operator still has to act on in that session).

Already ruled out: the Handed off bullet itself is correct; the defect is only the unconditional clause.

Suggested fix (HOLD LOOSELY): "…its clearing command is to record it; recording converts it into a hand-off only when its next action belongs to someone other than the operator or this session. An item whose next action is the operator's stays outstanding however it is recorded."

Redactions: none needed; no consumer detail used.

Instruction to engine-dev: reproduce first, then decide the shape. Treat the
suggested fix as a hypothesis, not a specification.
