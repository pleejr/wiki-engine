---
slug: distill-finish-rerun-after-merge-tool-retired-worktree-gives-no-verdict
outcome: open
received: 2026-12-18
---

HANDOFF — engine defect report
slug: distill-finish-rerun-after-merge-tool-retired-worktree-gives-no-verdict
boundary: generic (engine-domain; contains no consumer-private context)

Title: On a pr-route vault, the documented "merge it, then rerun distill-finish.sh" fails with exit 2 when the merge tool has already retired the session worktree, and the rerun prints no VAULT or REVIEW lines, so distill step 5 has nothing to judge and the session closes without a verdict

Engine version: v3.13.0
Still live at that release: read bin/distill-finish.sh at the v3.13.0 tag (origin/main b142dd9) and in the installed plugin copy; the --work existence check exits 2 before any landing, retire or close-check step runs.

Observed:
  1. A session in a pr-route vault committed its distill in the session worktree and ran
     distill-finish.sh --work <vault>/.worktrees/<session> --repo <repo A> --repo <repo B>.
     Output: lint passed; pushed wt/<session>; four REVIEW lines (two extra worktrees and two
     open pull requests in repo A and repo B, both the session's own, both waiting on the
     operator); "VAULT OUTSTANDING — 1 item(s): pull request #N is not merged: merge it, then
     rerun distill-finish.sh". The session wrote no SAFE TO CLOSE / NOT SAFE TO CLOSE line here.
  2. The session merged #N with a merge helper that removes the linked worktree holding the
     merged branch and deletes the local branch (that helper has a keep-worktree option; the
     session did not use it).
  3. The rerun, same arguments, printed only:
       distill-finish: --work <vault>/.worktrees/<session>: no such directory
     and exited 2. No VAULT line, no REVIEW lines.
  4. The session then removed its two clean worktrees, never wrote a SAFE TO CLOSE or NOT SAFE
     TO CLOSE line, and closed its terminal space as if safe. The two open pull requests that
     the step-1 REVIEW lines named, and which skill step 5 classes as outstanding (their next
     action is the operator's), were left with no one watching the pane.
Expected: the rerun the script itself prescribes works after any merge route, including one
  whose cleanup already retired the worktree: it recognises the session's branch as merged,
  fast-forwards canonical, still runs step 7 for each --repo, and ends with a VAULT line.
  Independently, skill step 5 should say that a finish run that ended without a VAULT line
  (exit 2) is not a basis for SAFE TO CLOSE.

Reproduction (generic):
  1. pr-route vault; vault-worktree.sh ensure; commit in the session worktree.
  2. distill-finish.sh --work <worktree> --repo <any repo with an open PR of yours> -> VAULT OUTSTANDING (PR not merged).
  3. gh pr merge <N> --squash --repo <vault remote>   (the vault pull request step 2 opened)
     git -C <vault> worktree remove <worktree>; git -C <vault> branch -D wt/<session>   (as the merge helper does)
  4. distill-finish.sh --work <worktree> --repo <same repo>
  -> "distill-finish: --work <worktree>: no such directory", exit 2, no VAULT/REVIEW output.

Failure shape: fail-closed at the script (it refuses), but fail-open in effect: the refusal
  removes the only input the close verdict depends on, and the skill gives no instruction for
  it, so the agent improvised a close past outstanding items.

Related, not duplicates (a fix here interacts with both):
  - distill-finish-pr-route-counts-an-earlier-merged-pr-as-this-landing (accepted at 3.4.1):
    a lookup by branch name with --state all matches an earlier landing's merged PR.
  - distill-finish-reopens-pr-after-remote-head-moved (open, received 2026-12-11): the same
    rerun-after-merge path in the pr route.
  No proposal on origin/main or in an open PR covers a missing --work directory.

Already ruled out:
  - Not the rerun-resurrects-merged-branch defect (fixed in 3.6.2): that path needs the worktree to exist.
  - Not a misread verdict: the session printed no verdict line at all; the step-1 REVIEW lines were correct.
  - Not the caller's cwd: the call ran from the home directory, per the skill.

Suggested fix (HOLD LOOSELY — may be wrong):
  (a) Persist what run 1 pushed (the tip SHA and pull request number, e.g. beside the
      worktree lease, keyed by session). When --work names a missing directory and canonical is
      known (WIKI_PATH, since the worktree root may be moved by WIKI_WORKTREE_ROOT), look up that
      exact pull request: MERGED -> fast-forward canonical, run step 7 for each --repo, print
      VAULT DONE; anything else, or no record -> run step 7 and print VAULT OUTSTANDING naming
      the open pull request or "worktree retired with no landing record". Never match by branch
      name: that reintroduces the 3.4.1 defect above. Never print DONE without a confirmed merge,
      including on a later rerun from a fresh ensure worktree, which is 0 ahead and would
      otherwise report "nothing new to land" over an unmerged pull request.
  (b) Skill step 5: "No VAULT line (the finish refused, exit 2) means NOT SAFE TO CLOSE until a
      rerun prints one"; and in step 4, tell the caller to merge with a route that keeps the
      worktree, or to rely on (a).
  (a) gives the first half of Expected; only (b) gives the second, since exit 2 still comes
  from other refusals.

Redactions: vault, repository and pull request names replaced by <vault>, <repo A>, <repo B>, #N;
  session id by <session>; the merge helper's name dropped.

Instruction to engine-dev: reproduce first, then decide the shape. Treat the
suggested fix as a hypothesis, not a specification.
