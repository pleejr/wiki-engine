---
slug: rag-dir-synced-by-cloud-file-provider
outcome: partially-accepted
reason: "Mechanism reproduced on a v3.11.0 macOS machine with Desktop & Documents sync on: brctl status lists paths under the vault's .rag and .worktrees (no conflict copy present at the time, so the copy itself was not reproduced). ACCEPTED: the ignore xattr on .rag, set in rag-setup.sh before the venv lands and in every rag-build.sh, so already-provisioned vaults are covered at their next distill; and removal of conflict copies, narrowed to rag-build's own outputs (index N.jsonl, vectors N.npz, N digits) so no other file in .rag is touched. DECLINED for .worktrees: a session worktree holds uncommitted, non-derived work, and for a vault under a synced folder the sync may be its only off-machine copy until it integrates; the derived-state argument does not apply. DECLINED: the synced-location warning, since the exclusion is automatic and a warning would ask the user to do what the tool already did. Not confirmed here that the attribute stops future conflict copies; it is the attribute iCloud Drive and Dropbox's File Provider honour, and failure leaves the prior cost, never a break. Shipped in v3.12.0."
received: 2026-12-01
---

HANDOFF — engine defect report
slug: rag-dir-synced-by-cloud-file-provider
boundary: generic (engine-domain; contains no consumer-private context)

Title: The derived .rag/ recall index is synced by a macOS cloud file provider, which leaves full-size conflict copies beside the live index

Engine version: v3.10.3
Still live at that release: `git grep -i "fileprovider\|nosync\|icloud\|Mobile Documents" origin/main` (described as v3.10.3) returns nothing; no script marks .rag/ as excluded from sync or warns about a synced vault path.

Observed: A vault cloned under a folder that macOS syncs to iCloud ("Desktop & Documents" sync) has its git-ignored, derived `.rag/` directory synced too: index.jsonl (~105 MB), vectors.npz (~22 MB) and the venv. After a rebuild, `.rag/` held a second file `index 2.jsonl` — 105 MB, mode 0600 (the mode of rag-build's mkstemp temp file), a different chunk count from the live index, and nine minutes older. That is the file provider's conflict-copy naming. Recall stayed correct because it reads only index.jsonl, so the copy is dead weight in the vault and in the user's cloud quota. `brctl status` also listed the vault's `.worktrees/` subtrees as syncing.

Expected: Derived, rebuildable recall state is never handed to a cloud sync provider. A full rebuild rewrites the whole file and syncing it gains nothing, so `.rag/` should be excluded from sync, or the user warned, without manual steps.

Reproduction (generic):
  1. On macOS with iCloud Desktop & Documents sync on, clone a vault under ~/Documents.
  2. rag-setup.sh, then rag-build.sh; run more builds as content changes (distill-finish runs one each time).
  3. ls <vault>/.rag
  -> eventually `index 2.jsonl` (or `vectors 2.npz`) appears beside the live file; `brctl status` lists paths under <vault>/.rag and <vault>/.worktrees.

Failure shape: fail-closed for recall (it keeps reading the correct file); the cost is disk and cloud-quota bloat that grows over time, plus sync traffic on every rebuild. Not data loss.

Already ruled out:
  - A rag-build crash leaving its temp file: the temp is named index.jsonl.*.tmp. This file is named "index 2.jsonl", which is the provider's naming.
  - Concurrent builds: no build.lock and no rag-build process were present.
  - Recall corruption: every tracked .md file was present in index.jsonl, none was edited after the build, and recall-hook.log showed normal `ok` runs.

Suggested fix (HOLD LOOSELY — may be wrong):
  - On darwin, rag-setup.sh (and rag-build.sh when it creates .rag/) sets the xattr `com.apple.fileprovider.ignore#P` = 1 on .rag/. The same could apply to .worktrees/ wherever the engine creates it. Workaround verified to apply: `xattr -w 'com.apple.fileprovider.ignore#P' 1 <vault>/.rag`. Not yet confirmed that it stops future conflict copies.
  - Alternatively or as well: warn in session-boot or rag-setup when the vault's real path sits in a synced location (under ~/Library/Mobile Documents, or ~/Documents / ~/Desktop when that sync is on).
  - Optionally, rag-build removes `index N.jsonl` / `vectors N.npz` conflict copies in .rag/, since everything there is derived.

Redactions: the vault name and absolute paths are replaced with <vault> and ~/Documents. Sizes and timings are as measured.

Instruction to engine-dev: reproduce first, then decide the shape. Treat the
suggested fix as a hypothesis, not a specification.
