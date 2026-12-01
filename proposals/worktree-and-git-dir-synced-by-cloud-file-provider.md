---
slug: worktree-and-git-dir-synced-by-cloud-file-provider
outcome: accepted
reason: "Reproduced live on the consuming vault at 3.12.0 under iCloud Desktop & Documents: git fetch failed with 'fatal: bad object refs/heads/wt/<session> 2'; 9 copies under .git (index 2..7, the ref, two reflogs) and 327 across one session worktree. ACCEPTED: the ignore attribute on the shared git dir and the worktree root, set by vault-worktree.sh ensure and distill-finish.sh (the operator chose exclusion over a warning, reversing 3.12.0's decision to leave .worktrees synced: a provider corrupting the repository is worse than no off-machine copy); and a sweep of conflict copies in .git before every fetch, removing only copies holding no data git lacks (index/admin files, symbolic or reachable ref copies) and keeping and naming the rest with a recovery command. ACCEPTED in report-only form: the session preflight names copies in .git and in each worktree as an action and changes nothing, since a hook does not mutate. DECLINED: deleting worktree-tree copies, which can collide with the user's real file names; they are counted, only beside their original. Shipped in v3.13.0."
received: 2026-12-01
---

HANDOFF — engine defect report
slug: worktree-and-git-dir-synced-by-cloud-file-provider
boundary: generic (engine-domain; contains no consumer-private context)

Title: A vault under a cloud-synced macOS folder gets conflict copies inside .git and the session worktree, and a duplicate ref breaks git fetch

Engine version: 3.10.3 scripts in use; 3.12.0 read for a fix.
Still live at that release: 3.12.0's CHANGELOG excludes only `.rag/` and states `.worktrees/` is deliberately not excluded; `sync-exclude-lib.sh` is the only bin file mentioning the File Provider attribute, and `vault-worktree.sh` does not call it. Nothing covers `.git`.

Observed: with iCloud "Desktop & Documents" on and the vault under `~/Documents`, one session ran `vault-worktree.sh ensure`, landed via `distill-finish.sh` (which retired the worktree), then ran `ensure` again at the same path several times. The File Provider then created conflict copies named `<name> 2`:
  - 805 untracked copies across the recreated session worktree (every tracked file, plus `.git 2`), all byte-identical to a file or a blob on `origin/main`;
  - 31 copies inside the shared git dir: `refs/heads/wt/<session> 2`, `worktrees/<session>/HEAD 2`, `index 2`, `gitdir 2`, `logs/HEAD 2`, and older sessions' `logs/refs/heads/wt/<id> 2`.
  Every vault session's `git fetch` then failed:
    fatal: bad object refs/heads/wt/<session> 2
    error: <remote> did not send all necessary objects
  Deleting the copies while sync was active regenerated them as `<name> 3` and `<name> 4` within seconds (status count rose from 805 to 2,693 entries).
Expected: the session worktree and the shared git dir never collect provider conflict copies, and no file under `.git` can make `git fetch` fail.

Reproduction (generic):
  1. Enable iCloud Desktop & Documents; clone a vault under `~/Documents`.
  2. `vault-worktree.sh ensure`; commit; `distill-finish.sh` (retires the worktree).
  3. `vault-worktree.sh ensure` again in the same session (same path), and repeat a land/retire cycle.
  -> `<name> 2` copies appear in the worktree and under `.git/`; `git fetch` fails on `refs/heads/wt/<session> 2`.

Failure shape: fail-closed for git (fetch refuses), but the worktree copies look like untracked work, so a later `git add -A` or a careless cleanup is a data-loss risk.

Already ruled out: the copies are not peer-session work (all byte-identical to tracked files or to blobs on main); the canonical checkout had none; 3.12.0's `.rag/` exclusion does not touch either location. Setting `com.apple.fileprovider.ignore#P = 1` on the folder holding the vault stopped new copies within a minute; after that, removing the session worktree, its branch and the session's copies under `.git`, then `git worktree prune`, restored `git fetch`.

Suggested fix (HOLD LOOSELY — may be wrong): set the ignore attribute on `.git/` and `.worktrees/` too (reusing `sync-exclude-lib.sh`), or have the session-start preflight warn when the vault sits under a synced folder; and have `distill-finish.sh` / `ensure` detect `* [0-9]` names under `.git/refs` and report them, since one such ref breaks fetch for every session. The 3.12.0 reason for not excluding `.worktrees/` (sync may be the only off-machine copy of uncommitted work) still stands; a warning may be the better trade there.

Redactions: vault path as `<vault>`/`~/Documents`, session ids as `<session>`, remote as `<remote>`; counts kept.

Instruction to engine-dev: reproduce first, then decide the shape. Treat the
suggested fix as a hypothesis, not a specification.
