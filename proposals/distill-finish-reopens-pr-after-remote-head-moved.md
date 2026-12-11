---
slug: distill-finish-reopens-pr-after-remote-head-moved
outcome: open
received: 2026-12-11
---

HANDOFF — engine defect report
slug: distill-finish-reopens-pr-after-remote-head-moved
boundary: generic (engine-domain; contains no consumer-private context)

Title: distill-finish.sh opens a new pull request on every rerun once the merged PR's head differs from the local session tip

Engine version: v3.13.0 (plugin); the vault's .engine-version records an older tag.
Still live at that release: reproduced against the installed v3.13.0 bin/distill-finish.sh; pr_at() at lines 186-190 still selects by `headRefOid == <local tip>`.

Observed: in a pull-request vault, the session's PR (#A) could not merge
("Base branch was modified") because other sessions kept merging to main. Running
`gh pr update-branch #A` added a merge commit to the remote head, and #A then
squash-merged. Rerunning distill-finish.sh reported "pull request #B is not merged",
where #B was a NEW pull request for the same session branch carrying the same
one-file change. Merging #B the same way and rerunning produced #C. The change was
already on main each time (`git diff --quiet origin/main -- <path>` clean).

Expected: once the session's content is on main, a rerun reports the vault landed
(VAULT DONE) and retires the worktree, without pushing or opening a pull request —
the same outcome the script already gives when the merged PR's head equals the
local tip.

Reproduction (generic):
  1. In a `publish = pr` vault, commit one change in a session worktree and run distill-finish.sh; it opens PR #A.
  2. Run `gh pr update-branch <#A>` (the remote head becomes a merge commit, not the local tip), then squash-merge #A.
  3. Rerun distill-finish.sh --work <worktree>.
  -> pr_at <local tip> finds no PR (the merged head differs), the branch is pushed again (the merge deleted it), and `gh pr create` opens #B.
  4. Repeat step 2-3 on #B -> #C.

Failure shape: fail-closed (it never reports DONE and keeps owing a PR; nothing is lost), but it loops and litters the repository with duplicate PRs.

Already ruled out:
  - Not a stale local main: canonical main fast-forwarded and contains the change.
  - Not the squash-divergence check near line 156: that covers canonical main, not the session branch's PR lookup.
  - The pushed-over-stale-tip branch (lines 198-210) does not apply: the remote branch was deleted by the merge, so the push succeeds.

Suggested fix (HOLD LOOSELY — may be wrong): before pushing, treat the session
branch as landed when `git diff --quiet origin/<main> HEAD -- <paths the session
changed since its base>` holds, or when any MERGED PR for the branch exists whose
merge commit's tree contains those paths' current content. Either should yield the
Expected (no push, no new PR, landed=1).

Redactions: repository, PR numbers and paths replaced with placeholders (#A, #B, #C, <path>, <worktree>).

Instruction to engine-dev: reproduce first, then decide the shape. Treat the
suggested fix as a hypothesis, not a specification.
