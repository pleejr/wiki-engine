# Changelog

All notable changes to the wiki-engine. Versioned with [SemVer](https://semver.org/): **MAJOR** = a breaking framework change (node removed/renamed, frontmatter-schema change) that needs a migration; **MINOR** = additive (new node/tool/skill/convention), adopt with `bin/adopt.sh`; **PATCH** = a backwards-compatible fix to a consumed component. `bin/engine-version.sh` reports the delta and flags MAJOR bumps.

**What gets a tag:** the engine is consumed by *installing a tag* (the plugin marketplace pins the latest release tag, and a vault's `.engine-version` names the tag its CI checks out), so tag + release **only** when a change touches what a consumer runs — `skills/`, `bin/`, `hooks/`, `SCHEMA.md`, `scaffold/`, the `CLAUDE.md` router (`LICENSE`/legal too). **Docs-only** changes (`README`, `USAGE`, comments, this file's prose) land on `main` **untagged** and ride along under `## [Unreleased]` into the next functional release.

## [Unreleased]

### Tests
- A new CI step proves that `lint-docs.sh` refuses a workflow file over 512000 bytes, at the byte. The check now reads `.yaml` files too, and the script's header lists all 14 checks. No release: only CI and the engine's own maintenance skills run this script.

## [3.14.0] — 2026-12-31

Minor — a page moved between vaults is deleted only when its text really arrived.

### Fixed
- **`crossover.sh finalize` could delete text that the destination never got** (data-loss). `import` reported a page as `written` without checking that it was. It did so after a failed write, for a page cut off at a byte that is not UTF-8 (macOS `sed`), for an older block pasted after a newer export, for a paste that mixed two exports, and for a page that had since left the destination. `finalize` compared the receipt with the export ledger and never with the page, so an edit made after the export was deleted unsent. `import` now reports `written` only while the page is there and was written from the text that the batch carries, and has a new status `write-failed`. A paste that mixes two exports is refused before the first write. `finalize` refuses when a page changed after its export, and names every such page.
- **`finalize` left links dangling.** Only a bare `[[slug]]` became a tombstone. A link with a label, to a heading, to a block, or inside a table now does too, and so does one in a file that is not valid UTF-8.
- **An interrupted `finalize` can be run again.** All pages are removed before the first link is rewritten.
- **A copy batch sent again without `--copy` turned into a move** (data-loss). `export` now refuses it.
- **`engine-proposal.sh push` promised a public fork that it never makes.** Without write access it stops before anything is published, and now says only that.

### Changed
- **All 13 skill texts are rewritten,** shorter in total and with each command checked against its script. Every rule that was left out is named in the pull request. The descriptions of `ingest` and `verify` are unchanged.
- `onboard` and `verify` name the session worktree for each check. Run from elsewhere, those checks read the main checkout, or changed it.
- `wiki-context` compares the tag alone for a repo page whose `ref` is a tag, as `upkeep.sh` does. It used to refresh such a page whenever the sha had moved.
- `adopt` checks a wired machine with all three `--wire-*` flags. Without them it could answer that nothing was left to do.

### Tests
- A new CI step covers the crossover cases above. It is red against 3.13.0.
- `evals/trigger-sets/` holds one set of prompts per skill, for a test of its description.
- `lint-docs.sh` fails on a workflow file over 512000 bytes. GitHub runs no job for one, so CI cannot report it. The guard on the global git config also reads `.github/scripts/`.
- The check for the stash warning no longer fails at random when a pipe closes early.

## [3.13.0] — 2026-12-01

Minor — the vault's git dir and session worktrees are kept out of cloud file sync on macOS.

### Changed
- **A vault under a synced macOS folder collected conflict copies inside `.git` and the session worktrees, and one copied ref broke `git fetch`** (fail-closed for git; a data-loss risk for a later `git add -A`). With iCloud "Desktop & Documents" on, the provider wrote `<name> 2` copies of `.git/index`, worktree admin files and `refs/heads/wt/<session>`, the last a ref name git refuses, so every fetch in the vault failed with `fatal: bad object refs/heads/wt/<session> 2`; a recreated session worktree held a copy of every tracked file. `vault-worktree.sh ensure` and `distill-finish.sh` now set the File Provider attribute `com.apple.fileprovider.ignore#P` = 1 on the shared git dir and the worktree root, and sweep conflict copies (`<name> N`, N digits) from the git dir before they fetch. A copy is removed only when it holds no data git lacks: `index`, `gitdir`, `commondir`, `COMMIT_EDITMSG` and `FETCH_HEAD` copies, and ref or `HEAD` copies that are symbolic or name a commit a valid ref already contains. Every other copy is kept and named, with `git branch rescued-<epoch> <sha>` for a ref naming an unreachable commit; `distill-finish.sh` owes it. The session preflight reports copies in `.git` and in each worktree (a copy counts there only beside its original) as an action and changes nothing. **This reverses 3.12.0's decision to leave `.worktrees/` synced**: a provider that corrupts the repository is worse than no off-machine copy, and the remote is that copy once a session lands. Excluding a folder that was already synced may remove it from iCloud, and so from another Mac syncing the same folder. Proposal: worktree-and-git-dir-synced-by-cloud-file-provider

### Tests
- A new CI step builds a vault with copied refs, index and reflog files, shims macOS on the Linux runner, and asserts: the precondition that fetch fails; the preflight reports and changes nothing; `ensure` marks `.git` and `.worktrees`, removes the inert copies with a named line, keeps the reflog copy and an unreachable-ref copy with its recovery, leaves a non-digit near-miss alone, and fetch works again; worktree copies count only beside their original. Eight checks are red against 3.12.0.

## [3.12.0] — 2026-12-01

Minor — the recall index is kept out of cloud file sync on macOS.

### Changed
- **A vault under a synced macOS folder uploaded its derived `.rag/` and collected full-size conflict copies** (fail-closed for recall; disk and cloud-quota growth). With iCloud "Desktop & Documents" on, a vault cloned under `~/Documents` had its git-ignored index (~100 MB), vectors sidecar and venv synced, and a full rebuild left `index 2.jsonl` beside the live file — the provider's conflict-copy name. Recall stayed correct because it reads only `index.jsonl`. `rag-setup.sh` and every `rag-build.sh` now set the File Provider attribute `com.apple.fileprovider.ignore#P` = 1 on `.rag/` (macOS only, idempotent, best-effort), and `rag-build.sh` removes conflict copies of its own outputs — `index N.jsonl` and `vectors N.npz`, N digits only — naming each. It runs in `rag-build.sh`, not only setup, so a vault provisioned earlier is covered by its next distill. The attribute is honoured by iCloud Drive and Dropbox's File Provider build but undocumented by Apple; if a release stops honouring it, the cost returns and nothing breaks. Excluding an already-synced `.rag/` may remove it from iCloud and so from other Macs syncing the same folder; it is rebuildable there with `rag-build.sh`. `.worktrees/` is **not** excluded: it holds uncommitted work, for which the sync may be the only off-machine copy. Proposal: rag-dir-synced-by-cloud-file-provider

### Tests
- A new CI step shims `uname` and `xattr` on the Linux runner and asserts the attribute on `.rag`, removal of `index 2.jsonl` / `vectors 12.npz` with a named line, four kept near-misses, no rewrite when already set, and no `xattr` call off macOS. Three checks are red against 3.11.0.

## [3.11.0] — 2026-12-01

Minor — the pre-commit gate regenerates a stale projects catalog instead of refusing the commit.

### Changed
- **`lint.sh --staged` repairs a stale `index.md` Projects catalog rather than failing check 5** (fail-closed). The catalog is a pure function of `projects/*.md` frontmatter, yet a commit that changed a project page without regenerating, or hand-edited a catalog line, was refused with `drift: … projects catalog is stale`, and the fix was always the same three mechanical steps; one consumer recorded the refusal ten times in two weeks across five skills, past a memory note naming the rule. `--staged`, the mode the vault `pre-commit` passes, now regenerates the block from the **staged** project pages and the **staged** `index.md`, writes it to the index with `update-index` (so it honours the `GIT_INDEX_FILE` git hands its hooks), regenerates the working tree's block to match, and prints one line saying so. An unstaged project edit never reaches the committed catalog, an unstaged hunk elsewhere in `index.md` is never staged, and no path other than `index.md` is touched. Existing hooks need no edit: they already pass `--staged`. The **skills** catalog keeps refusing — its input is the engine release, and a hook behind a lagging plugin pointer would commit the previous release's catalog. `gen-projects-index.sh --check` and `lint.sh` without `--staged` still only report, so CI is unchanged. Proposal: pre-commit-regenerates-a-stale-projects-catalog

### Tests
- A new CI step stages a project page without regenerating, hand-edits a catalog line beside an unstaged `index.md` hunk and an unstaged project page, and makes a real commit through the scaffolded `pre-commit`; it asserts the staged catalog is correct, the unstaged work stays unstaged, nothing but `index.md` is staged, `--check` still exits 1, and the whole-vault lint still refuses. Eight of its checks are red against 3.10.3.

## [3.10.3] — 2026-11-30

Patch — a vault with no recall index says so at session start and at distill.

### Fixed
- **A vault with no `.rag` index had recall off with no signal anywhere** (fail-open). `.rag/` is git-ignored, so a fresh clone starts without an index; `recall-hook.sh` exits at its index guard before it writes its log, `distill-finish.sh` skipped the rebuild without a word, and the banner said nothing, so only `doctor.sh` knew. The session preflight now prints one `recall: off` line naming `rag-setup.sh` (no runtime) or `rag-build.sh` (runtime, no index), with a note that a first build can take tens of minutes on CPU; `distill-finish.sh` prints `recall index not rebuilt` when it skips. Both are informational, never an ACTION or a NOT SAFE TO CLOSE item, because recall is optional. `RAG_RECALL_HOOK=0`, the hook's own off switch, silences both for a vault kept without recall. Proposal: rag-missing-index-is-silent

### Tests
- A new CI step pins the preflight line in both states, its off switch, and silence for an indexed vault; the distill-finish step adds one check that the skipped rebuild is named. Four of the checks are red against 3.10.2.

## [3.10.2] — 2026-11-23

Patch — `wire-machine.sh --wire-claude-md` imports the engine router under a `CLAUDE_CONFIG_DIR`.

### Fixed
- **A vault wired under a `CLAUDE_CONFIG_DIR` loaded without the engine router** (fail-open: the session looked normal). The scaffolded vault `CLAUDE.md` imports the router as `@~/.claude/plugins/data/wiki-engine-wiki-engine/engine/CLAUDE.md`; with `CLAUDE_CONFIG_DIR` set, the plugin data lives under that directory, `~/.claude/plugins/data` does not exist, and the import resolved to nothing, so the router and its hard safety rule were silently absent. An `@`-import cannot name a variable, so the template cannot carry the fix. When the config dir is not `~/.claude`, `--wire-claude-md` now also writes `@$CLAUDE_CONFIG_DIR/plugins/data/wiki-engine-wiki-engine/engine/CLAUDE.md` (the stable pointer the boot hook maintains) into the config dir's `CLAUDE.md`, once, on a line of its own; `--check --wire-claude-md` reports it missing. Under the default config dir, compared as a physical path so a trailing slash or a symlink counts, nothing changes. A machine already wired re-converges with `wire-machine.sh --wire-claude-md`, or through `adopt`. Proposal: scaffold-engine-import-ignores-claude-config-dir
- Docs that named `~/.claude` where the code resolves `${CLAUDE_CONFIG_DIR:-~/.claude}`: `new-wiki.sh` and `wire-machine.sh` help, `onboard` steps 2 and 5, and the `propose` intake review check, whose shell test now reads the config dir.

### Tests
- The `CLAUDE_CONFIG_DIR` CI step adds five checks: both imports written once each after two runs, starting from a file that already imports the vault with no trailing newline; `~/.claude/CLAUDE.md` untouched; `--check` naming a missing router import; the vault import but no router line under the default config dir; and none under a symlinked, slash-ended spelling of it. The first and third are red against 3.10.1.

## [3.10.1] — 2026-11-19

Patch — RAG pins: `fastembed` 0.9.1, `onnxruntime` 1.32.0, `numpy` 2.5.5.

### Changed
- **Pins:** `fastembed` 0.9.0 → 0.9.1, `onnxruntime` 1.31.0 → 1.32.0, `numpy` 2.5.4 → 2.5.5; `doctor.sh` named all three on every consumer session. Measured against the old pins in `uv` venvs on cpython 3.12.13, 3.13.14 and 3.14.10: install clean, `uv pip check` compatible, 28 packages, 768-dim embeddings bit-identical (cosine 1.0, max component delta 0.0) on every interpreter, both with all three moved and with only onnxruntime moved. The instrument was checked first: onnxruntime 1.29.0 → 1.30.0 on the same corpus reproduces its known drift (max delta 1.2e-04), and the baselines agree across interpreters (delta 0.0). No reindex. `huggingface_hub` stays on 1.33.0: fastembed 0.9.1 still requires `huggingface-hub<2.0`.

## [3.10.0] — 2026-11-19

Minor — `distill` sizes itself to the session: a fact-only session takes a light path.

### Added
- **`distill` step 0.5, triage.** When every durable change the session made is a re-read of a fact the vault already records (a date, a status, a count, a "read at" time) and the session had no scope change, wrong assumption, recurrence or reasoned choice, distill takes the **light** path: it corrects each stale line in place, replaces the note sweep with one ruled-out line naming each candidate class, and skips the log line. Anything else, or any doubt, takes the full path unchanged. Steps 0, 4 and 5 (isolation, landing, the close verdict) run on both paths, and the light verdict reads `light distill: <k> line(s) corrected; ruled out: scope, assumption, recurrence, decision`, so a wrong triage is visible. A session with nothing stale and nothing produced says `nothing to distill` and still runs steps 4 and 5.

### Tests
- The distill-finish CI step adds case I: an empty session worktree lands with `VAULT DONE — nothing new to land`, rc 0, and is retired, pinning what the light path's `nothing to distill` relies on. The property already held at 3.9.3, so this is a regression pin; a mutated landing message turns it red. Three skill-text checks pin that the light path keeps steps 0, 4 and 5, that doubt picks full, and that the light verdict names its path and ruled-out classes; all three are red against 3.9.3.

## [3.9.3] — 2026-11-17

Patch — `rag-setup.sh` restores pip when only its metadata survived.

### Fixed
- **3.9.2's pip repair missed the shape a real vault had** (fail-open: the re-sync still failed, now with a message). The vault's `.rag/venv` kept `pip-*.dist-info` but had lost the `pip/` package, and `ensurepip` decides "already installed" from that metadata, so it reported `Requirement already satisfied` and changed nothing. `rag-setup.sh` now removes pip metadata whose package directory is gone before running `ensurepip`.

### Tests
- The pip-repair CI step adds that fixture: a normal venv with `site-packages/pip` deleted and its `dist-info` left in place. Against 3.9.2, "pip is restored when only its metadata survived" is red; 3.9.2's `--without-pip` fixture never had metadata to mislead `ensurepip`.

## [3.9.2] — 2026-11-17

Patch — `rag-setup.sh` restores pip in a pip-less venv; `update.sh` reports a failed re-sync.

### Fixed
- **A pip-less `.rag/venv` failed every RAG re-sync** (fail-open: recall kept working on stale deps with no clear notice). Every step of `rag-setup.sh` is a pip call, so a venv created without pip, or with pip later removed, died on `No module named pip`, and `update.sh` dropped that failure without a message of its own. `rag-setup.sh` now runs `ensurepip` (offline, bundled with CPython) when the venv has no pip, and `update.sh` prints `update: RAG deps NOT re-synced` with the command to rerun. Found while adopting 3.9.1 into a vault whose venv had no pip.

### Tests
- A new CI step builds a venv with `--without-pip`, runs `rag-setup.sh`, and requires no `No module named pip`, pip present afterwards, and the requested package installed. Against 3.9.1, all three are red.

## [3.9.1] — 2026-11-17

Patch — one `rag-build.sh` per vault: a second caller hands its request to the running build.

### Fixed
- **Concurrent index builds exhausted host memory** (fail-closed for the index, resource exhaustion on the host). Two `distill-finish.sh` runs a minute apart each launched `rag-build.sh` on the same vault, so two embedders ran at once (about 16G each on a 24G host) and raced to replace `index.jsonl` and `vectors.npz` separately; a build that began before a sibling commit landed could also replace the newer index last. `rag-build.sh` now holds `<vault>/.rag/build.lock` through `lock-lib.sh`. A caller that finds it held records the request in `.rag/build.owed` (including `--force`), prints `rag-build: deferred — …` and exits 0 at once; the holder makes one more pass before releasing, so any number of deferred callers costs one extra pass. A lock whose holder has died is reclaimed, and `RAG_BUILD_MAX_PASSES` (default 5) bounds the loop. `distill-finish.sh` step 4 reports a deferred rebuild as handed to the running build rather than as rebuilt.

### Tests
- A new CI step runs two builds against a slow threaded stub embedder that records the most requests in flight at once, and requires a maximum of 1, the second caller to defer, a page written mid-build to be indexed, and the lock released with nothing owed. It also checks that a dead holder's lock is reclaimed and that a deferred `--force` is served by the next holder. Against 3.9.0, the in-flight check reads 2 and is red.

## [3.9.0] — 2026-11-17

Minor — `distill-finish --work` keeps the caller's shell out of the worktree it deletes.

### Added
- **`distill-finish.sh --work DIR`** names the session worktree instead of reading it from the current directory. The `distill` skill now runs `distill-finish.sh --work "$WORK"` from outside the worktree, and §0 says to edit and commit by absolute path and `git -C "$WORK"` rather than `cd`. Without `--work` the old behaviour is unchanged; `--work` naming the canonical checkout is refused (exit 2) as the current directory being canonical always was.

### Fixed
- **A finished distill stranded the caller's shell in a deleted directory** (fail-closed: the next command is refused, nothing is lost). The script required the caller to stand in `$WORK` and then retired `$WORK` in step 6, so a harness whose shell keeps its cwd between commands refused the next command after every successful distill. A child process cannot move its caller's shell, so step 6 of `distill-finish.sh` and `vault-worktree.sh gc <path>` now print `your shell is inside the retired worktree — cd "<canonical>"` when the caller's directory was inside what they removed, and nothing otherwise. The `mine` skill's own `gc "$WORK"` gets the same no-`cd` instruction.

### Tests
- A new CI step lands and retires a worktree with `--work` from canonical and checks that no notice is printed; refuses `--work` at canonical; checks that the old in-tree call still lands and prints the `cd` notice; checks that `gc` prints the notice from inside its target and not from canonical; and checks that the skill invokes `--work "$WORK"`. Against 3.8.1, 8 of its 12 checks are red.

## [3.8.1] — 2026-11-17

Patch — every engine lock takes `mkdir(2)` directly; Ubuntu 26.04's `mkdir(1)` can admit two racers.

### Fixed
- **Locks stopped excluding anyone on Ubuntu 26.04** (fail-open, duplicated and interleaved writes). Ubuntu 26.04 ships uutils coreutils as `/usr/bin/mkdir`; its 0.10.0 release reported success to two or more of six processes racing to create the same directory on 70 of 300 rounds measured on a hosted runner. Every engine lock was such a `mkdir` test, so two SessionEnd captures of one repo both appended (a duplicate block, interleaved with its twin), two `vault-worktree.sh integrate` runs could both hold the vault lock, two `upkeep.sh` runs could both rewrite the queue, and `distill-finish.sh` could age out a buffer a capture was writing. The new sourced `bin/lock-lib.sh` provides `lock_mkdir`, which calls `mkdir(2)` through perl, else python3, and falls back to `mkdir(1)` only on a host with neither; all four scripts now lock through it. macOS's BSD `mkdir` was never affected.

### Tests
- A new CI step races `lock_mkdir` with six contenders for 300 rounds and requires exactly one winner every round, reports the same race against the runner's `mkdir(1)` as a control, and fails if any `bin/*.sh` still takes a lock with a bare `mkdir` test. On the hosted runner, `lock_mkdir` defined as `mkdir(1)` is red; the class gate is red against 3.8.0 on all four call sites. The existing "two sessions ending together" capture check, red intermittently on `main` since the runner moved to 26.04, is green.

## [3.8.0] — 2026-11-15

Minor — prompt recall reads a binary vector sidecar and waits up to 12s instead of 6s.

### Changed
- **The recall hook waits up to 12s, not 6s** (`RECALL_DEADLINE_MAX`), under a `hooks.json` timeout raised from 10s to 16s. On one consumer vault the 3.7.4 log showed 8 of the first 13 real-session runs stopped at 6s, so most prompts waited 6s and got no recall. A prompt can now wait up to 12s before it is sent; `RAG_RECALL_DEADLINE` still only lowers it.

### Added
- **`.rag/vectors.npz`, a vector sidecar.** `rag-build.sh` writes the index's vectors as one float32 array, with each chunk's file, line, heading, and text, stamped with the inode, size, and mtime of the `index.jsonl` it was cut from. `recall.sh` reads it instead of parsing every vector as JSON text: on a 6,751-chunk vault a query took 0.81–1.02s instead of 1.87–2.01s, with byte-identical results on the queries compared. `index.jsonl` stays the source; a sidecar whose stamp does not match, or that cannot be read, is ignored and recall reads `index.jsonl` as before. It is written only when the build's Python has numpy, removed when a build cannot write it, and loaded with `allow_pickle=False`.

### Tests
- A build with numpy writes the sidecar and one without does not; recall from it equals recall from `index.jsonl`; with `index.jsonl` blanked in place (same stamp) recall still answers, proving the sidecar answered, and after the stamp moves it does not; a torn sidecar falls back; a build that cannot write one removes a stale one. The deadline checks now expect 12s. Against 3.7.5 the sidecar and deadline checks are red; with the stamp comparison removed, the stale-sidecar check is red.

## [3.7.5] — 2026-11-15

Patch — `distill-finish.sh` no longer counts a merge it has not pulled as the session's own work.

### Fixed
- **An empty session opened a pull request GitHub refuses** (fail-closed). The count of commits to land was taken against canonical `main` alone, which can sit behind `origin/main` after a merge not pulled locally. On the `publish = pr` route a session with no commits then pushed an empty `wt/<session>` branch and reported `VAULT OUTSTANDING` with "No commits between main and wt/<session>". It now counts only commits in neither canonical `main` nor `origin/main`, the base `vault-worktree.sh ensure` normally cuts from, and takes the "nothing to land" path.
- **The direct route had the same defect in two forms.** An empty session integrated the peer's commit and reported `1 commit(s) landed`; with the peer's file left untracked in canonical, the blocked fast-forward told it to resolve a conflict in its own worktree. The same count fixes both.
- **The "nothing to land" path keeps canonical current.** When the branch is already on `origin/main` but not on canonical `main` (a rerun after a merge-commit merge), it fast-forwards canonical to `origin/main` as `integrate`'s reconcile does; a fast-forward blocked by a file is reported and owes nothing, and a canonical `main` that has diverged from `origin/main` is reported as outstanding, because the next `integrate` refuses it, unless its content equals `origin/main` and it is clean, the squash-merge state `integrate` adopts.
- **A detached canonical checkout is refused** (exit 2) instead of read as `HEAD`, which counted a real commit as nothing to land and retired its worktree (fail-open).

### Tests
- Canonical `main` one commit behind `origin/main`: on the pull-request route a session with no commits must report `VAULT DONE` and push no branch, and on the direct route (fast-forward blocked) it must report `VAULT DONE` with nothing landed; all are red against 3.7.4. A session with a commit must still open its pull request. A rerun after a merge-commit merge must fast-forward canonical `main`; an empty session over a diverged canonical `main` must report the divergence, and over a content-equal squash state must not; a detached canonical must be refused with rc 2 and the session's worktree kept.

## [3.7.4] — 2026-11-15

Patch — the prompt recall hook ends a slow recall itself, silently, before the harness timeout, and logs how often it does.

### Fixed
- **A slow recall surfaced "UserPromptSubmit hook ... timed out after 10s — output discarded"** (fail-closed). `recall-hook.sh` had no bound of its own and relied on the 10s `hooks.json` timeout, so a recall slowed by load was killed by the harness with a visible error instead of ending quietly as documented. It now stops `recall.sh` after `RAG_RECALL_DEADLINE` seconds (at most 6, the default) and exits 0 with no output. `recall.sh` now execs its embedder, so that kill reaches the process doing the work, and a signal sent to the hook's process group still reaches it. A deadline that is not a number in (0, 6] uses 6, since a longer one hands the run back to the harness timeout.
- **A `json.py` in the directory a hook ran from could run in place of the standard library.** `recall.sh` read its Python from stdin, which puts the working directory first on `sys.path`; it now drops that entry before importing anything. The recall hook's own Python steps, the capture hook's payload parser and the plugin-metadata readers in `plugin-lib.sh` run with `-I`.

### Added
- **`<vault>/.rag/recall-hook.log`** — one line per prompt recall: time, `ok` / `deadline` / `error` / `interrupted`, seconds taken, and the deadline in force. Kept under about 256K. It makes the share of prompts that miss the deadline a reading, which the deferred index-format speed-up needs before it can be decided.

### Tests
- An embedder that answers after 30s: the hook must exit 0 with no output inside the deadline (red against 3.7.3 at 31s), and the embedding process must hang up its connection (red when `recall.sh` does not exec it). A TERM to the hook's process group must stop the embedding process. `RAG_RECALL_DEADLINE=inf` and `=20` must both run for the maximum, not zero and not longer (red without the cap). A planted `json.py` in the working directory must not run (red without the `sys.path` filter). The log must record `deadline` and `ok` runs. The `hooks.json` timeout must outlast the stdin timeout plus the maximum deadline plus 1s.

## [3.7.3] — 2026-10-27

Patch — `engine-proposal.sh submit` fetches main before cutting the proposal branch.

### Fixed
- **`submit` cut the proposal branch from a stale `origin/main`** (fail-closed). It never fetched, so a clone behind the remote produced a branch whose tree, against the remote's main, reverted later work; when that span touched a workflow file GitHub refused the push with a token-scope error. `submit` now fetches `origin/main` first, and an unreachable remote warns and still prepares locally.
- **`push` blamed write access for every refusal.** When a push is refused and the fetched `origin/main` is not an ancestor of the branch, it now names the stale base and the discard-and-resubmit fix.

### Tests
- A clone one commit behind its bare origin must branch from the remote tip; an unreachable origin must warn and prepare; a refused push must name the stale base only when the base is stale (red against 3.7.2).

## [3.7.2] — 2026-10-27

Patch — the projects catalog's `### Other` bucket is ordered the same under every awk.

### Fixed
- **`gen-projects-index.sh --check` passed on macOS and failed on Linux CI** (fail-closed). Statuses outside planned/active/paused/done were emitted with `for (s in seen)`, which walks the awk's hash order, so BSD awk, mawk and gawk wrote different catalogs from the same pages. The rows already arrive C-sorted by status, so Other now follows their first-appearance order, which is the sorted order on every awk. A catalog committed by 3.7.0 with two or more unknown statuses regenerates once.

### Tests
- Eight unknown statuses must render under Other in C-sorted order, under each of `awk`, `mawk`, `gawk` and `original-awk` the runner has (red against 3.7.0 under BSD awk).

## [3.7.1] — 2026-10-27

Patch — summary volatility markers match whole words, so `spending` no longer reads as `pending`.

### Fixed
- **A word marker matched inside a longer word** (fail-closed). The scaffold marker list held bare words, so `pending` flagged "track AWS spending per ticket" and blocked the commit, and `shipped`, `blocked`, `deployed` and `remains` had the same shape. Each word marker is now anchored with `\b` on both sides, as `complete\b` already was on one; the numeric version, date and fraction markers are unchanged. The fix is in the data, not the matcher: a vault's own marker list is still matched exactly as written.

### Tests
- `spending`, `upending` and `impending` must pass and `pending review` must still fail (red against 3.7.0).

## [3.7.0] — 2026-10-22

Minor — `integrate` refuses on a `publish = pr` vault and points at `distill-finish.sh`.

### Changed
- **`vault-worktree.sh integrate` refuses on a `publish = pr` vault** (exit 2), naming `distill-finish.sh`. On that route main moves only by the pull request's merge; integrating first fast-forwarded local main to the pre-squash commit with a success line and nothing pushed, and the squash then left it diverged from origin (fail-open). The route is read from the session worktree, then canonical, as `distill-finish.sh` reads it; `direct` and an undeclared route are unchanged.

### Fixed
- **The canonical-commit refusal named `integrate` as the landing on every vault.** On `publish = pr` it now names `distill-finish.sh`, which pushes the branch and opens its pull request; `direct` and an undeclared route keep the `integrate` line.

### Tests
- A `publish = pr` vault: the refusal must name `distill-finish.sh` and not `Integrate when done`, and `integrate` must exit 2 without moving main (red against 3.6.2). The same vault switched to `direct` must keep the hint and integrate.

## [3.6.2] — 2026-10-22

Patch — `distill-finish.sh` stops re-pushing a session branch that already merged.

### Fixed
- **A rerun after the merge recreated the deleted head branch, and the session's next landing could not land** (fail-closed). The pull-request route pushed before it looked up the pull request, so a rerun after a squash-merge that deleted `wt/<session>` pushed it back at the merged tip, printed `VAULT DONE`, and left the next landing in that session refused as non-fast-forward, with a new pull request opened against the stale head that conflicted with main and ran no checks. It now looks up the pull request for the tip first and skips the push when it is MERGED. A refused push replaces the remote tip only when that tip is already landed — in main, or the head of a merged pull request — and only with `--force-with-lease` on that exact tip, so a head left by an earlier release is recovered and any other remote work is reported, never overwritten.

### Tests
- A rerun after the merge must leave the deleted head branch absent, and a landing over a head resurrected at a merged pull request's tip must replace it (both red against 3.6.1); a remote tip that is neither in main nor a merged head must be left as it was.

## [3.6.1] — 2026-10-14

Patch — four pinned RAG deps move to their newest releases, with embeddings bit-identical.

### Changed
- **Pins:** `fastembed` 0.8.1 → 0.9.0, `onnxruntime` 1.30.0 → 1.31.0, `numpy` 2.5.3 → 2.5.4, `tokenizers` 0.23.2 → 0.23.3. Measured against the old pins in `uv` venvs on cpython 3.12.13, 3.13.14 and 3.14.6: install clean, 28 packages, 768-dim embeddings bit-identical (cosine 1.0, max component delta 0.0) on every interpreter, including with only onnxruntime moved. The instrument was checked first: re-running onnxruntime 1.29.0 → 1.30.0 on the same corpus reproduces its known drift (max delta 2.7e-04). No reindex. fastembed 0.9.0 still requires `huggingface-hub<2.0`, so hub stays on 1.33.0 and `doctor.sh` keeps reporting 2.x as held back.

## [3.6.0] — 2026-10-14

Minor — `distill` audits the session's running processes before its close verdict.

### Added
- **`bin/session-processes.sh`** lists the OS processes under this Claude Code session from one `ps` snapshot: tool shells, what they started, the harness's own processes as information, and on Linux the orphans that still carry this session's id. It ends with an `AUDIT` line counting what it examined, exits 1 while session-owned processes run and 2 when no session is above it, never lists a peer session's processes, and never signals anything.

### Changed
- **`distill` step 5 runs the audit instead of trusting the task list** (fail-open before: an unbounded `until` loop the session had forgotten read as nothing running). Each entry is judged legitimate (bounded, purpose still open: outstanding) or not (orphaned, unbounded, or done: stopped with a one-line record, or reported). The verdict line states the audit's count. Subagents, monitors and scheduled wakeups are not OS processes, so the task-list check stays beside it.

### Tests
- A fake session root holds an unbounded loop in a tool shell, a marker-less harness shell, a non-shell harness process and an orphan, beside a peer session with its own loop and orphan. CI asserts the loop is session-owned with exit 1, the harness entries are harness, the audit's own shell and every peer process are absent, a missing marker over-reports, an idle session exits 0, and no session exits 2. Each assertion went red against a mutated copy of the tool.

## [3.5.0] — 2026-10-14

Minor — `distill` lists a recorded hand-off under `SAFE TO CLOSE` instead of blocking on it.

### Changed
- **A pushed item that waits on someone else no longer blocks the close verdict.** Step 5 counted every `REVIEW` item the session made as outstanding, so a pull request awaiting another person's review read `NOT SAFE TO CLOSE` with "merge it" as a clearing command the operator could not run. An item is now *handed off* when it is pushed, its next action belongs to someone other than the operator or the session, and a ticket or the project page records that wait; the `SAFE TO CLOSE` line gains a `; handed off: <item> (<where recorded>)` tail for each. An unrecorded one stays outstanding, cleared by recording it. Running work, uncommitted edits, unpushed branches and the vault's own unmerged pull request stay outstanding.

## [3.4.1] — 2026-10-06

Patch — `distill-finish.sh` counts only the pull request whose head is the branch's current tip.

### Fixed
- **A reused branch name landed a commit that never reached main** (fail-open). A session lands every change on the same `wt/<session>` branch, so `gh pr list --state all` also returns its earlier, merged pull requests; the script took the first, read MERGED, skipped the create, printed `VAULT DONE` and retired the worktree while the new commit sat only on the branch. It now keeps only the pull request whose `headRefOid` is the current tip: an earlier merged one opens a new pull request, and a rerun after this tip's pull request merged still reports done. Reported from a consumer vault on its third landing in one session.

### Tests
- A `gh` stub serves a pull-request list through the caller's `jq` expression: an earlier MERGED entry at another tip must yield a new pull request and `VAULT OUTSTANDING` with the worktree kept (red against 3.4.0), and a MERGED entry at this tip must yield done.

## [3.4.0] — 2026-10-06

Minor — a `release` skill cuts one engine release and confirms it is live.

### Added
- **`release`.** Decides whether a change earns a tag, chooses the SemVer level from the CHANGELOG's own rules, writes the section with its title previewed through `bin/release-title.sh`, moves the four version pins together (the pairing `lint-docs.sh` check 11 enforces), merges through CI judged by run status, pushes one annotated tag on the merge commit, and reads the release back from the workflow run, `gh release view` and `engine-version.sh --latest-tag` — never `gh release create`, which wins the race with the workflow and keeps a bare title. It ends by handing adoption to the consuming vault. It carries two rules learned today: insert a CHANGELOG section before the line that *starts* with a version heading, since the header paragraph names `## [Unreleased]` in prose and splicing there shipped a truncated paragraph in 3.1.0; and parse a changed workflow file before pushing, since one that does not parse runs no checks at all. Drafted by an earlier session and preserved from its uncommitted trees on `feat/release-skill` and `wip/release-skill-main`; this is the later of its two drafts.

### Changed
- **`drain` ships through `release`** (§2 step 6).

## [3.3.1] — 2026-10-06

Patch — `distill-finish.sh` on a `publish = pr` vault opens the session's pull request instead of reporting "pull request #null".

### Fixed
- **The pull-request route never opened its pull request.** The lookup interpolated `.[0]` of `gh pr list`, which on an empty list prints `null null` and exits 0, so the branch read as having pull request "null", the create was skipped, and the VAULT line asked the operator to merge `#null`. The lookup now uses `.[0] // empty`. Reported from a consumer vault on its first pull-request-route run.
- **A failed `gh pr create` reported a guess.** Its stderr was discarded and the fallback said "gh unavailable?"; the VAULT line now carries gh's own last line, and says when gh is not installed.

### Tests
- The CI `gh` stub answers `pr list` the way gh does — the JSON list passed through `jq` with the caller's `-q` expression — instead of printing nothing, which is why the create path shipped untested. Red against 3.3.0. A second stub makes `pr create` fail and asserts gh's reason reaches the VAULT line.

## [3.3.0] — 2026-10-06

Minor — the commit path lints what changed, and `mine` counts recorded procedures instead of guessing. Completes `checkpoint-becomes-distill`.

### Added
- **`lint.sh --changed REF` and `--staged`.** Per-file checks look at the changed pages only, a sub-linter runs when one of its inputs changed, and link resolution and the two catalogs always run. A deleted or renamed page widens to the whole vault, since another page may link to it. The first line says which scope ran. Whole-vault stays the default. `distill-finish.sh` lints `--changed` against canonical's main; the pre-commit template uses `--staged` when the engine it finds supports it, and the full lint otherwise, so an older engine behind a lagging pointer is never refused over an unknown argument. A vault keeps the hook it adopted; refresh `.githooks/pre-commit` from the template to get it.
- **`procedure: <verb>-<object>` on memory notes, and `bin/procedures.sh`.** A note that records a procedure carried out names it with one kebab-case key whose verb is in `bin/skill-verbs.txt`; `lint-memory.sh` rejects any other shape. `procedures.sh` lists keys with their note count, first and last `created:` and span, filtered by `--min` and `--span-days`. `distill` reuses an existing key when the steps match; `mine` starts from `procedures.sh --min 3 --span-days 14` and falls back to tag clusters for history recorded before the key existed.

### Declined
- **A generated memory section in `index.md`.** It would have meant backfilling a `summary:` into ~180 notes and replacing a hand-ordered section with a mechanical one; the operator kept it hand-written. `lint-memory.sh` already warns when a note is missing from the index.

### Tests
- CI covers the scoped lint (a clean change passes past an untouched page's existing problem; a new problem in the change is caught; a deletion widens to the whole vault; `--staged` sees only the staged set) and the procedure key (three malformed shapes rejected, a good one accepted, counts and span filters exact). Whole-vault `lint.sh` output is byte-identical to 3.2.2 on a 187-note vault.

## [3.2.2] — 2026-10-06

Patch — adoption run by `update.sh` from a session worktree writes its tracked files into that worktree.

### Fixed
- **Adoption wrote tracked content into canonical behind a session's back.** `update.sh` writes its own changes in the caller's worktree, but it ran the adoption steps against canonical, so a step that writes a tracked file — the `.gitattributes` from 3.2.1's `log.md` union, and equally `.gitignore` entries, new node folders, repo-ref normalisation and the summary baseline — left an untracked file in canonical while the session committed from its worktree. Found landing 3.2.1 into a vault. `adopt.sh` takes `--tree DIR`, the steps that write tracked content write there (`${TREE:-$WIKI}`, so a step run without a tree behaves as before), hook wiring stays on canonical, and `update.sh` passes its own tree.

### Tests
- CI runs `update.sh` from a session worktree on a vault that predates the union attribute and asserts the attribute lands in the worktree and canonical stays clean; red against 3.2.1. The five existing adoption steps pass unchanged. The fixture resolves its temporary path physically, because on macOS `/var` is a symlink and `update.sh` matches the working directory to the vault by path.

## [3.2.1] — 2026-10-06

Patch — two defects in 3.2.0's `distill-finish.sh`, both found by landing this release's own adoption with it.

### Fixed
- **A publish route declared in the commit being landed was refused.** The route was read from canonical's `.wiki-gates.conf`, so a vault's first `distill` — the one that adds `publish = direct` — was told it declares no route. It is now read from the session's tree first, then canonical: the same canonical-first shape as the pre-commit skew note fixed in 3.1.0.
- **Two sessions that both appended to `log.md` conflicted at integrate.** Every session appends there, so parallel `distill` runs tripped on a conflict with no real disagreement in it. `log.md` now merges with git's `union` driver, which keeps both sides' lines: new vaults get it from `new-wiki.sh`, and existing vaults from a new add-only adoption step, `adopt.d/45-vault-log-union.sh`, which appends `log.md merge=union` to `.gitattributes` once (commit it with the adoption).

### Tests
- The finish step now covers a route declared only in the landing commit (red against 3.2.0), two sessions each appending a log line and landing at once (both lines on `main`), and the adoption step in check mode, then twice (written once). Its first fixture deleted `.gitattributes` from the work tree only, which git answers from the index, so it was not a pre-union vault; the fixture now removes it from the index and asserts the attribute is gone before testing.

## [3.2.0] — 2026-10-06

Minor — `distill` keeps the judgement and hands every mechanical step to `bin/distill-finish.sh`, then says whether the session is safe to close.

### Added
- **`bin/distill-finish.sh`.** Run from the session worktree after the commit: refuses an uncommitted tree, regenerates the projects catalog, lints, lands the branch by the vault's **declared** route, rebuilds recall, ages out the capture buffer, retires the worktree, and prints `VAULT DONE` or `VAULT OUTSTANDING` with the command that clears each item. `--repo DIR` adds `REVIEW` lines for other repositories the session touched (uncommitted paths, unpushed branches, extra worktrees, open pull requests); only the session can attribute those, so it reads them.
- **The publish route is declared in `.wiki-gates.conf`** — `publish = direct` (integrate, then push `main`) or `publish = pr` (push the branch, open its pull request, never integrate). A vault without it is refused with exit 2, naming the setting: the route used to be inferred from the vault's `CLAUDE.md`, and a wrong inference is how a pull-request vault once diverged its own `main`.

### Changed
- **`distill` is the judgement only**, under 700 words (was ~2,200): project state, durable notes, a log line only when no other skill already logged the work, the commit, then `distill-finish.sh`. It ends with `SAFE TO CLOSE` or `NOT SAFE TO CLOSE` and one line per outstanding item, from three sources: the script's `VAULT` line, the `REVIEW` lines the session recognises as its own, and the session's own running shells, monitors and subagents, which no script can see.
- **The capture buffer ages out instead of being pruned block by block.** A `raw/sessions/YYYY-MM.md` whose newest block is older than 60 days (`--window-days`) is deleted in canonical under `rag-capture.sh`'s lock; the current month's file never is. A block held only repo, HEAD and commit subjects, all recoverable from git and the transcript, so the per-block judgement and its marker lines are gone. This resolves `checkpoint-buffer-backlog-counts-headers-not-live-blocks`.
- **Native-memory pruning left the default path.** It is scratch the operator manages; `distill` no longer walks it.

### Tests
- CI runs `distill-finish.sh` on scaffolded vaults with bare origins: an undeclared route is refused; a direct vault integrates, pushes and retires its worktree; an uncommitted tree is refused; an old buffer month is deleted and the current one kept; a pull-request vault pushes its branch and never moves `main`; a touched repository's uncommitted file is reported and left alone; and two sessions finishing at the same moment both land, each retiring only its own worktree. Every assertion is `bash -e` safe, and the checker is shown to fail on a false condition.

## [3.1.1] — 2026-10-06

Patch — `lint-links.sh` and `lint-memory.sh` cost grows with the vault, not with its square. Output is unchanged byte for byte.

### Changed
- **`lint-links.sh` resolves every link in one pass and one join.** It ran a `grep` over the whole slug list for every link, so cost grew as links × pages. Now one `awk` extracts every page's links (same fence and code-span stripping) and one join against the slug set keeps only the unresolved ones. The near-miss search runs once over those, skipping edit distance where the lengths already differ by more than two and the component-run test where the first component is absent, which cannot change a result. On a 187-note vault: 7.7 s → 0.36 s; on a copy three times larger: 68.7 s → 2.3 s.
- **`lint-memory.sh` reads every note in one pass.** It forked eight frontmatter reads, a link extraction, a slug-list `grep` per link and an `index.md` `grep` per note. One `awk` now computes all of it, and the loop only prints. 6.1 s → 0.9 s; on the 3x copy, 28.2 s → 3.7 s.
- **Full `lint.sh` on the same vault: 17.9 s → 5.3 s**, output identical. This is part of the scaling work in the open `checkpoint-becomes-distill` proposal; the changed-file lint it also asks for comes with the `distill` finish script.

### Fixed
- **The CHANGELOG intro paragraph was cut mid-sentence in 3.1.0.** The 3.1.0 entry was spliced in by searching for `## [Unreleased]`, which the intro paragraph also contains in prose, so everything from that mention to the real section was overwritten. The paragraph is restored; entries are now placed before the first line that *starts* with a version heading.

### Tests
- CI counts the processes each lint launches, through PATH shims, at 20 and 60 notes, and fails if the count grows. A control shows the counter sees per-note growth. Against v3.1.0 the counts were 160 → 440 and 390 → 1150; now 18 and 9 at both sizes. A wall-clock ratio was tried first and rejected: process start-up dominates a CI-sized fixture, so the old lints also scaled about 3x there and the bound would have passed against the defect.

## [3.1.0] — 2026-10-06

Minor — `distill` no longer offers the mining pass; the pre-commit skew note reads the record the commit carries.

### Changed
- **`distill` neither offers nor starts `mine`.** Its last section ended every wrap-up by offering the mining pass and, on accept, starting it in a subagent, which made mining a step of every session. Mining is now strictly operator-invoked: the section, the subagent prompt and the `spawn-session.sh` path are gone from `distill`, and `mine`'s description no longer says it is offered. `spawn-session.sh` itself is unchanged. CI fails if `distill` again offers, starts, forks or spawns `mine`, proven red against the 3.0.0 text. This is step 7 of the open `checkpoint-becomes-distill` proposal, shipped ahead of the rest.

### Fixed
- **The pre-commit release-skew note compared against canonical's `.engine-version`, not the record the commit carries.** A MAJOR migration committed from a session worktree stages the new release while canonical still records the old one, so the note fired on exactly that commit and advised gating it with the release being left behind. The template now reads the staged record, then the committing tree's, then canonical's. A real skew in the staged record is still reported (near-miss in CI). Report only, as before: the exit status never changes.
- **Vaults keep the hook they adopted, so adoption now says when it predates this fix.** `adopt.d/30` prints a NOTE when the installed pre-commit reads canonical's record without the staged one, naming the template to refresh from. Adoption still never edits the hook.

### Added
- **`lint-docs.sh` check 13: a skill's name starts with an approved verb.** The house rule for new skills is `<verb>` or `<verb>-<object>`; the verbs are `bin/skill-verbs.txt` and the names kept on purpose are `bin/skill-name-exempt.txt` (closed to new skills; `wiki-context` is the one engine entry). A new skill whose first word is not on the list fails the gate, naming the file and the word. CI proves it with a non-verb name, a verb glued to its object, a verb-led name, and a negative control that removes a verb and expects the skill using it to fail.

## [3.0.0] — 2026-10-06

Major — seven skills are renamed to start with a verb. Nothing else changes.

### Changed
- **Renamed skills.** `checkpoint` → `distill`, `skill-candidates` → `mine`, `wiki-repo` → `ingest`, `engine-proposal` → `propose`, `wiki-adopt` → `adopt`, `wiki-onboard` → `onboard`, `crossover` → `export`. The skills' behavior and bodies are unchanged; only the directory, `name:` and references move.
- **The four skills Claude invokes on its own were scored against their old names** with `trigger_eval.py --as-name` (2 runs per query, sonnet) and shipped only because they held: `checkpoint` 12/13 → 12/13, `skill-candidates` 12/12 → 12/12, `wiki-repo` 11/11 → 11/11, `engine-proposal` 9/12 → 10/12. `adopt`, `onboard` and `export` are run by hand and were not scored. Raw results are in the skills repository under `write-skill/references/trigger-eval-results/rename-2026-10`.
- **Kept on purpose:** `wiki-context` (its control prompt does not trigger even under the current name, so no rename could be validated), `prove-the-test-can-fail`, `drain`, `update` and `verify`. Across the rename trial, names that echo the words people type routed better than a shorter verb: five skills lost routing when they were shortened, which is why the verb-led names were left alone.
- **No alias is kept.** An alias is a second description competing for the same prompts, so the old names stop resolving.
- **The context-window nudge reads `distill soon` / `distill now`** in the status line, and CI asserts the new text.

### Migration
- **A vault's `[[checkpoint]]`, `[[skill-candidates]]`, `[[wiki-repo]]`, `[[engine-proposal]]`, `[[wiki-adopt]]`, `[[wiki-onboard]]` and `[[crossover]]` links stop resolving** once the old skill directories are gone, so `lint-links.sh` fails until they are rewritten to the new names. Rewrite the links only; dated prose in `log.md`, `proposals/` and `raw/` describes what happened under the old name and stays as written.
- **Live instructions that name a renamed skill** (an always-on `CLAUDE.md`, a preferences note, an output style) need the new name by hand: Claude will not map the old one.
- **Each machine needs `claude plugin update wiki-engine` and a restart** before the new names load.

## [2.8.1] — 2026-10-02

Patch — fastembed 0.8.1 and huggingface_hub 1.33.0, and `doctor.sh` stops recommending a release the stack cannot install.

### Changed
- **Pins:** `fastembed` 0.8.0 → 0.8.1, `huggingface_hub` 1.32.0 → 1.33.0. Measured against the old pins in six `uv` venvs on cpython 3.12.13, 3.13.14 and 3.14.6: install clean, 28 packages, 768-dim embeddings bit-identical (cosine 1.0, max component delta 0.0) on every interpreter. No reindex.

### Fixed
- **A pinned release the stack cannot take is held back, not actionable.** `rag_deps_check.py` took the newest release from `pip list --outdated`, which ignores what other packages allow. fastembed 0.8.x and tokenizers both require `huggingface-hub<2.0`, so `doctor.sh` and the freshness cron flagged hub 2.1.1 as an actionable bump no pin set could install. The checker now reads every installed distribution's requirements. A blocked release is reported as held back, naming who holds it, and stays informational. The newest release the stack *does* allow stays actionable (`1.32.0 -> 1.33.0 (newest allowed; 2.1.1 is held back: …)`). Without `packaging` the old report stands.
- **README described the preflight as asking the remote.** Since 2.5.0 `session-preflight.sh` is network-free and the newer-release lookup belongs to `plugin-updates`; the README still said "vs the newest release tag on the remote (a once-a-day lookup". Found by the vault verify pass at v2.8.0.

CI asserts the hold, its marker-gated near-miss, prerelease skipping, and all three report shapes against a fake two-distribution fixture. The step is red against 2.8.0.

## [2.8.0] — 2026-10-02

Minor — the SessionEnd capture no longer holds session exit.

### Changed
- **The capture hook returns at once; the scan runs detached.** The host waits on a SessionEnd hook, and `rag-capture.sh` at a workspace root runs git in every child repo: ~10 s per exit at ~90 repos (5.8 s on a 90-repo fixture). A stalled exit invites a second interrupt, which cancels every SessionEnd hook still running, so the capture was lost anyway. The hook now sets `RAG_CAPTURE_DETACH=1`. It reads the payload and checks the vault in the foreground, then re-runs itself once in a new session (`setsid`, or python3/perl `setsid(2)` where the binary is absent) and exits 0. On the same fixture the hook returns in 0.05 s and all 90 blocks land. `RAG_CAPTURE_DETACHED=1` stops a second hop. Nothing in the path invokes `claude`. A direct CLI run without the variable stays synchronous and keeps its stdout.
- **Failures in the detached run are logged by name.** Output goes to `${XDG_CACHE_HOME:-~/.cache}/wiki-engine/capture/rag-capture.log`, outside the vault, trimmed past ~256 KB. A non-zero exit writes `rag-capture: FAILED (exit N)`.

### Fixed
- **Concurrent captures are serialized per buffer.** Two sessions ending together both read the buffer before either wrote, so the repeat filter missed the twin and filed a duplicate. A per-buffer `mkdir` lock now covers read-compare-append. A stale holder is stolen; after `RAG_CAPTURE_LOCK_WAIT` seconds (default 60) the run proceeds unlocked with a warning, so the worst case stays a duplicate block, never a lost one.

### Declined
- Speeding up the scan instead: cost still scales with repo count, so it shrinks the stall rather than removing it.

CI runs the hook's own command from `hooks/hooks.json` against a slow-`git` fixture. It asserts the hook returns within 3 s, that a process-group kill after it returns loses no block, and that the transcript pointer survives the detach. It also asserts two concurrent same-repo captures file one block, a failed detached run names itself in the log, and the direct CLI stays synchronous. Five assertions are red against 2.7.0.

Proposal: rag-capture-sessionend-should-not-hold-exit

## [2.7.0] — 2026-10-01

Minor — semantic recall runs on every prompt, and ranks better when it does.

### Added
- **A UserPromptSubmit recall hook.** Recall was correct and almost never ran. Its only trigger was the `wiki-context` skill, and over 30 days two machines logged 2 recall calls in about 600 transcripts. The plugin now runs `recall-hook.sh` on each prompt (`"timeout": 10`). It hands the model up to five `file:line` pointers as context, never page text. It stays silent on slash commands, prompts under four words, vaults with no index, and prompts where no page stands clear of the rest. It always exits 0 and never calls `claude`. Measured cost: 0.52 s per prompt on a 1,325-chunk index, 0.88 s on 3,975. `RAG_RECALL_HOOK=0` turns it off.
- **`recall.sh --min-gap F`.** Returns nothing unless the best page scores F above the mean of the top 20. The hook gates on 0.04. An absolute floor separated on-topic from off-topic prompts poorly: on 34 on-topic and 18 off-topic prompts, 0.62 kept 24/34 and fired on 4/18, while a 0.04 gap kept 32/34 and fired on 7/18. `--min-score F` adds an absolute floor.

### Changed
- **Queries carry the model's query instruction.** bge, mxbai and arctic models are trained with an instruction on the query side only, and recall sent queries bare. `rag_embed.py` now applies a per-model prefix (`RAG_QUERY_PREFIX` or `query_prefix` in `.rag/config.json` overrides it; `""` disables). Documents are unchanged, so no re-index is needed.
- **`index.md` and `log.md` are left out of recall results.** Both mention nearly every page, so they took about a fifth of the top-5 slots while pointing at the page that should have been returned. `--include-hubs` keeps them; `RAG_HUB_FILES` changes the list.
- **One result per page.** Recall returned chunks, so a page with two matching sections took two of five slots. It now returns each page's best chunk.

Measured on a 34-query paraphrase set over the engine's own vault, with the same index: hits in the top 5 rose from 82% to 97%, first-place hits from 62% to 68%, and MRR from 0.73 to 0.79. Swapping the embedder did not help: bge-small, nomic-embed v1.5, arctic-embed-m-long and mxbai-embed-large all scored at or below bge-base.

### Known gap
- About 30% of chunks exceed bge's 512-token window, so roughly a fifth of indexed text is never embedded. Chunking at 2,000 characters fixed the coverage, but top-5 rose only from 97% to 100% and first place fell from 68% to 65%. That is within the noise of 34 queries and costs every vault a full re-embed, so the chunk size is unchanged in this release.

CI asserts hub exclusion, one result per page, the query instruction, both gates, and the hook's silent paths: short, slash, off-topic, disabled, no index, unreachable embedder. It also asserts the hook's wiring and timeout, and that it never invokes `claude`. Nine of the assertions are red against 2.6.1. The off-topic assertion is red with the gap gate disabled.

## [2.6.1] — 2026-10-01

Patch — `checkpoint` no longer integrates a change that ships by pull request.

### Fixed
- **A pull-request vault skips `integrate`.** `checkpoint` §0 told every vault to run `vault-worktree.sh integrate` once its writes were committed. In a vault that ships by branch → pull request → squash-merge, integrate fast-forwards canonical `main` to the session's commit, the squash lands a different commit with the same tree, and the post-merge `pull --ff-only` fails with `ahead 1, behind 1`. §0 now routes by how the vault publishes: straight to `main` integrates as before; by pull request, push the branch, let the merge move `main`, fast-forward canonical, then `gc`. §5's `rag-build` waits for the commit to be on canonical `main` by either route. `skill-candidates` copied the same step in two places and takes the same route.
- **`lint-docs.sh` check 12.** Every line in a worktree-taking skill that prescribes integrate must name the pull-request route on the same line. A line saying *not* to integrate passes. The header now lists all twelve checks; 10 and 11 were missing from it.

CI asserts an unconditional integrate step in `checkpoint` or `skill-candidates` fails the gate and names the file, and a negated one passes. The first assertions are red against 2.6.0.

Proposal: checkpoint-integrate-step-diverges-a-pr-bound-vault

## [2.6.0] — 2026-09-22

Minor — the session-start banner is silent when nothing is wrong.

### Changed
- **No more `wiki-engine vX ✓` line.** Since 2.5.0 the `plugin-updates` plugin reports every installed plugin's currency at session start, so the engine's all-clear repeated it one line above. `session-banner.sh` now prints only warnings: a running release that disagrees with the vault's `.engine-version`, a `session-checks.d` fragment, or `⚠ N other session(s) writing — take a worktree`. With none of them, `session-boot.sh` sends no `systemMessage`. The model-facing preflight detail and the status line are unchanged.

CI asserts a healthy boot shows the user no banner and that a vault-record mismatch still reaches it. The first check is red against 2.5.1.

## [2.5.1] — 2026-09-22

Patch — `update.sh --wiki <worktree>` wrote nothing and printed a rerun that repeated the refusal.

### Fixed
- **A linked worktree passed as `--wiki` is treated as a worktree.** Run as `update.sh --wiki "$PWD"` from a session worktree, the script took the worktree for the vault. The tree to write then compared equal to it, which read as "standing in canonical". On a gated vault it deferred everything, exited 0, and printed a rerun passing the same worktree back as `--wiki`. `update.sh` now splits the two. The main checkout is the vault for adoption, the RAG venv and the gate question. The named worktree receives `.engine-version`, the engine page and the catalog, staged. This works from any cwd. The reporter's suggestion to exit non-zero on a deferral was not taken: from a real canonical checkout the deferral is the designed outcome with a runnable next step, and the misleading case no longer reaches it.
- **Canonical reached through a symlink is no longer written.** `resolve_wiki_root` compared the shell's logical path with git's physical `--show-toplevel`. Under a symlinked prefix (`/tmp` and `$TMPDIR` on macOS) canonical read as "another worktree" and came back in its physical spelling. `update.sh` then saw a tree different from the vault and wrote and staged tracked content in canonical, past the gate. It is fail-open, and the sibling of a mismatch `vault-worktree.sh` fixed earlier. The comparison is now physical on both sides, and the logical path is still what is returned.

CI asserts both cases. With `--wiki <linked worktree>`, from inside it and from an unrelated cwd, the write and stage land there, canonical is untouched, and no hint repeats the worktree. A symlinked canonical path still defers. Each case is red with its fix reverted.

## [2.5.0] — 2026-09-22

Minor — the session-start "newer release" lookup moves out of the engine into the standalone `plugin-updates` plugin, which checks every installed plugin.

### Changed
- **`session-preflight.sh` no longer looks up the newest release tag.** The question was never specific to the engine: a machine can sit behind on any plugin, and a directory marketplace is never refreshed by Claude Code's auto-update. The `plugin-updates` plugin in `pleejr/skills` now asks it at session start for **every** installed plugin, with the same two rails (a lookup rate-limited per marketplace, a comparison every session), and needs no engine. Install it with `claude plugin install plugin-updates@pleejr`. The preflight keeps what only the engine knows: how the running release relates to the vault's `.engine-version`, and a leftover 1.x submodule or hook.
- **A matching vault record is said, not implied.** The banner prints `the vault's .engine-version matches (vX)`. A banner holding only the plugin line read the same as a check that never ran.
- The preflight deletes the old lookup cache, `.wiki-engine-update` and `.wiki-engine-update.ran`, so no later reader trusts a tag nothing refreshes. `WIKI_ENGINE_UPDATE_CHECK` and `WIKI_ENGINE_CHECK_INTERVAL` are now no-ops. `doctor.sh` and the `update` skill still ask the remote on demand.

### Migration
- A machine that relied on the banner's "newer release" nudge installs `plugin-updates@pleejr` (from `pleejr/skills`). Without it, the engine still flags a plugin older than the vault's record, but not a release nobody has installed yet.

CI asserts the preflight makes no network call, removes the old cache, states a matching record, and does not call a lagging record a match. Red against 2.4.2 on three of five. The update-remedy check moved to the plugin-older-than-record branch, the one that still prints the command.

## [2.4.2] — 2026-09-22

Patch — a current engine said nothing, so a working release check looked like a missing one.

### Fixed
- **The banner now says when the engine is current.** `session-preflight.sh` printed only the plugin line when no newer release existed, which read the same as a check that never ran. It now prints `wiki-engine: current — latest release vX (looked up 2h ago)`, or `ahead of the latest release vX` on an engine-dev tree. The `WIKI_ENGINE_UPDATE_CHECK=0` opt-out stays silent.
- **A cached tag behind the running release is re-fetched at once.** Found live: the cache held `v2.3.0` while `v2.4.1` ran. The plugin moved after the last lookup, so a newer release could have landed since, and the daily interval would hide it for up to a day. The preflight now re-fetches when the cached tag is behind the running release, once per running release. The release that last looked up is kept in a sidecar, `.wiki-engine-update.ran`, so an engine-dev tree ahead of the remote does not pay the timeout on every boot. The cache itself keeps its two fields, because a session still on the previous release reads the same file and would misparse a third column into its tag.

CI asserts the current line and its lookup age, the immediate re-fetch, the unchanged cache format, and a single re-fetch per running release. Red against 2.4.1 on four of five; the once-per-release check was shown to fail with its guard removed.

## [2.4.1] — 2026-09-22

Patch — with marketplace auto-update on, nothing asked for the vault record to catch up.

### Fixed
- **A vault record behind the running plugin is now offered to the assistant, not only printed.** Auto-update installs a new release in the background, and the next session loads it. The "newer release available" nudge clears at that point, because the plugin matches the latest tag. The only remaining trace was a banner line, `its CI runs that tag until update.sh records vX`. That line never reached the ACTION-REQUIRED block, so the vault's `.engine-version` could lag the plugin indefinitely. `session-preflight.sh` now queues an offer to record the release (the `update` skill or `update.sh`) when the plugin is newer in the same MAJOR. It is an offer, not a warning: no `⚠`, and nothing is written until the user confirms.

CI asserts the offer appears when the record lags, carries no `⚠`, and is absent when the record matches the running release. Red against 2.4.0 on one of four.

## [2.4.0] — 2026-09-22

Minor — updating the engine and recording it in the vault now takes one session and one restart, not two sessions.

### Changed
- **`update.sh` records the release installed mid-session, not the one the session started on.** It records the release it belongs to, and the `update` skill calls it through `CLAUDE_SKILL_DIR`, which is fixed when the session starts. So after `claude plugin update` in a session, `update.sh` found its own old release, printed `.engine-version already records` it and did nothing. The only fix was to restart and run it again in the new session. Now it reads the host's `installed_plugins.json` (`engine_installed_root` in `plugin-lib.sh`). When that registry names a newer release than the one running, it hands off to that release's `update.sh`, once (guarded by `WIKI_ENGINE_UPDATE_HANDOFF`). It never hands off to an older or identical release. With no registry it behaves exactly as before, without an error.
- **The engine pointer follows the handoff.** Session start writes `plugins/data/wiki-engine-wiki-engine/engine`, and the vault's pre-commit, the status line and the vault's `CLAUDE.md` import all read it. Left alone, the commit that records the new release would be checked by the old one — the skew the gate already warns about. The handoff moves the pointer only when it names the engine being replaced, so a pointer aimed at a development checkout stays where it is.
- **The `update` skill runs the update itself after one confirmation.** It runs the `to update:` command that `doctor` printed, then `update.sh` in the same session, then asks for a restart so the new skills and hooks load. The session banner and `engine-version.sh` give the same order.

CI builds two plugin caches (9.9.0 and 9.10.0) and a registry, then runs the old cache's `update.sh`. It asserts the new release is recorded, the handoff is reported and the pointer moves. It also asserts none of these happen when the pointer names another engine, when the registry names the running release or an older one, when there is no registry, or when the sentinel is set. Red against 2.3.0 on three of eight.

## [2.3.0] — 2026-09-21

Minor — the status line can show that a backgrounded script is still running.

### Added
- **`statusline.sh --segment activity`: this session's shell work in flight.** The host's spinner runs only while a turn does, and a backgrounded command outlives its turn — the tool call returns at once, the spinner stops, and nothing on screen says the script is still running. `activity` prints a spinner frame and the count of this session's live tool shells, and nothing when there are none. It reads the process table: children of the nearest ancestor whose argv0 is `claude` that run as `<shell> -c … shell-snapshots/snapshot-…`, minus its own ancestry. Walking up from itself is what keeps another session's work out of the count. A finished task disappears with its process, so there is no marker for a crash to strand. The frame advances once per render per session; set `statusLine.refreshInterval` to `1` to animate it. Not in the default row.
- **It degrades to silence, never a wrong count.** The invocation shape is host-internal; if it changes, or the client is not named `claude`, nothing matches and the segment prints nothing.

CI builds a real process tree — bash invoked as `claude`, children sourcing a `shell-snapshots/` file — and asserts silence outside a session and when idle, the count with two live shells, silence for the same children without the snapshot shape, that the segment run inside a tool shell does not count itself, that the frame advances, bold and NO_COLOR, and that the default row is unchanged. Red against 2.2.0 on six of ten.

Proposal: statusline-activity-segment

## [2.2.0] — 2026-09-21

Minor — the status line can report subscription usage before it is a problem.

### Added
- **`statusline.sh --segment rl-all`: every rate-limit window, always on.** `rl` answers "am I about to hit the wall?" and is gated at 80%, so it says nothing while there is still a choice to make; it also reads only the 5-hour window. The other question — "how much have I spent, and do I start the long task now or after the reset?" — needs the figure before it is a problem and needs the 7-day window, the one that constrains a heavy week. The segments contract let a foreign row style a segment but never un-gate its silence, so the only way to get that figure was to hand-roll it in the local row. `rl-all` prints `5h N%`, `7d N%` and a gateway `spend N%` for each window the host reports and nothing for one it omits, in the context gauge's bands (calm below 70%, amber at 70%, red at 85%), truncated so 84.9% never escalates; the spend limit can exceed 100% and stays red. Listed by `--segments`; not in the default row.

### Changed
- **The context gauge's bands live in one function.** `_band` serves both `ctx` and `rl-all`, so escalation means the same thing across the row. `rl` is untouched.

CI asserts every window, a partial payload, silence and exit 0 on six empty or malformed inputs, each band edge including 84.9 and 104, NO_COLOR, and that `rl` and the default row are character-identical to the previous release. Red against 2.1.1 on eight of twelve.

Proposal: statusline-rl-always-on-and-weekly

## [2.1.1] — 2026-09-21

Patch — the update remedy was a dead end on a directory-marketplace machine.

### Fixed
- **Every "run `claude plugin update wiki-engine@wiki-engine`" was wrong on a machine whose marketplace is a DIRECTORY source.** That command installs whatever the machine's marketplace advertises, and a directory marketplace advertises whatever a local clone says — so it answers `already at the latest version (2.0.2)` for as many releases as ship, while `doctor.sh` (which asks the remote with `git ls-remote`) reports the new one. Both true, about different sources, with nothing saying so. Found on a consumer machine minutes after v2.1.0 shipped: the new session nudge fired correctly and pointed at a command that could not work there. Pre-existing in `engine-version.sh` since 2.0.0; the nudge only made it per-session.
- **One remedy, rendered from the host's own plugin registry.** `engine_update_remedy` (`bin/plugin-lib.sh`) reads `installed_plugins.json` for the marketplace this plugin came from and `known_marketplaces.json` for how that marketplace is advanced. On a directory source it prints `git -C <clone> pull --ff-only && claude plugin marketplace update <name> && claude plugin update wiki-engine@<name>`; everywhere else the plain command, unchanged. **Fail-open and silent** — no registry, no `python3`, unreadable JSON: the plain command, no error. The five scripts that printed the line by hand (`engine-version.sh`, `session-preflight.sh` ×2, `update.sh`, `engine-proposal.sh`) now render it, and the `update` skill hands over the line `doctor` printed instead of restating one from memory.

CI pins the directory form, both controls (a github marketplace keeps the plain command; no registry falls back quietly), that the session banner carries it, and a **class gate** that fails the build if any script under `bin/` or `adopt.d/` hardcodes the command again — five sites is how one of them came to be wrong. Red against 2.1.0 on four of seven.

## [2.1.0] — 2026-09-21

Minor — the session banner tells you a newer release exists again.

### Added
- **The update nudge is back, rate-limited.** Until v1.79.1 `session-preflight.sh` delegated to `engine-version.sh` and the banner said *update available*. v2.0.0 removed that call along with the submodule path and nothing replaced it: the marketplace only advances the plugin when someone runs `claude plugin update`, so a machine could sit three releases behind with the banner, the status line and `.engine-version` all reading green. Found exactly that way — a second machine still on 2.0.2 after 2.0.3–2.0.5 shipped, its banner silent and correct. The docs were never wrong (`SCHEMA.md` and `USAGE.md` were rewritten at 2.0.0 to describe the narrower check); the trade was simply never named.
- **Two rails, deliberately separate.** The **network lookup** runs at most once per `WIKI_ENGINE_CHECK_INTERVAL` (default `86400`s) and is bounded by `WIKI_ENGINE_NET_TIMEOUT` — the SessionStart path passes 4 seconds inside its 30-second hook budget, because a hook must never be the slow thing in a boot. The **comparison** runs every session against the cached TAG, so the nudge clears the moment the plugin moves instead of lingering until the cache expires; caching a verdict would nag for a day after the update landed. A failed lookup keeps the tag it had and still stamps the attempt, so an offline machine pays the timeout once a day rather than every session. `WIKI_ENGINE_UPDATE_CHECK=0` disables the lookup outright.
- **`engine-version.sh --latest-tag`** prints only the newest release tag and exits, so a caller that wants to cache the answer never has to recognise a sentence written for a human. Its stdout stays empty when there is no remote or the lookup fails; the exit status carries that.
- **A MAJOR release is worded as a migration and withholds the one-line command.** A patch or minor nudge hands over `claude plugin update wiki-engine@wiki-engine`; a MAJOR one names the CHANGELOG migration and says not to update without the user's confirmation.

### Changed
- **The release comparison lives in one place.** `engine_bump_level` (`bin/plugin-lib.sh`) answers `same`/`ahead`/`MAJOR`/`minor`/`patch`, and `engine-version.sh` and the banner both read it. The two had no shared definition, and a guard and its writer drifting apart over one question is a defect this engine has already shipped (`ensure-hook.sh`, v1.54.0).

CI pins both rails and both silences: the nudge names the release and the remedy, the status line gets `engine vX→vY`, a fresh cache answers with the remote deleted and does not re-fetch, updating the plugin clears the banner *and* the status fragment with no new lookup, an offline run keeps the known tag, MAJOR reads as a migration and offers no command, the opt-out touches nothing, and the two quiet cases — running the newest release, and running ahead of it — stay quiet. Red against 2.0.5 on eight of fifteen assertions, green on the seven controls in both states.

## [2.0.5] — 2026-09-20

Patch — the skew NOTE adoption added in 2.0.3 was silenced by a comment.

### Fixed
- **`30-vault-git-hooks.sh` matched `.engine-version` against the whole hook, comments included.** The reference hook's own engine-resolution comment names the file, so a vault whose installed `pre-commit` predates 2.0.3 — the exact vault the report exists for — read as already carrying the release comparison and got no NOTE. Found by adopting 2.0.4 into a real vault: the pointer named 2.0.2 while `.engine-version` said v2.0.4, the commit was gated by the older hook, and adoption said nothing. The check now strips comments and matches the remaining code through a here-string rather than a pipe, since `… | grep -q` under `pipefail` can report failure via SIGPIPE and would silence the NOTE rather than raise it. CI pins both directions: a hook naming `.engine-version` only in a comment is reported, and the shipped template is not — red against 2.0.4. Found while draining, and fixed in the same cycle rather than filed, since it is the 2.0.3 change's own adoption path.

## [2.0.4] — 2026-09-20

Patch — the three pinned RAG deps `doctor.sh` was reporting, moved together.

### Changed
- **`scaffold/rag-requirements.txt`: `onnxruntime` 1.29.0 → 1.30.0, `numpy` 2.5.2 → 2.5.3, `huggingface_hub` 1.30.0 → 1.32.0.** Nothing automates this file — `dependabot.yml` declares only the `github-actions` ecosystem and the freshness cron reports drift rather than acting on it — so `doctor.sh` named all three on every consumer session. Re-derived at intake on the COMBINED set, which no report had tested (each was measured alone): six fresh `uv` venvs on cpython 3.12.13 / 3.13.14 / 3.14.6, install clean, `uv pip check` compatible, 28 packages each, 768-dim embed through `BAAI/bge-base-en-v1.5` on every venv. Combined drift against the current pins: cosine 0.9999997, max |per-component delta| 1.254e-04, identical to four significant figures on all three interpreters, with the baselines agreeing across interpreters at 0.0 — so the interpreter is not a confound and the whole drift is `onnxruntime`'s. Proposals: `bump-pinned-onnxruntime-1-30-0`, `bump-pinned-numpy-2-5-3`, `bump-pinned-huggingface-hub-1-32-0`.
- **The file's `onnxruntime` warning now states the general claim instead of one instance.** Two consecutive minor steps each measure ~1e-04 (1.28.0 → 1.29.0: 1.5e-04; 1.29.0 → 1.30.0: 1.25e-04), so the drift is **cumulative**: the figure to reason about is the distance from the release a store was built under, not from the previous pin. At this magnitude no reindex is implied and nothing reorders retrieval; the header keeps the instruction to measure each step, because two points do not prove a rate. The wording call the reporter explicitly handed to intake, taken rather than deferred.

## [2.0.3] — 2026-09-20

Patch — a write-time refusal named the drift, not the engine skew behind it.

### Fixed
- **The vault's `pre-commit` never said which engine RELEASE it ran.** The stable pointer it follows is written once per session, by the boot hook, from the plugin root Claude Code hands it — so a `claude plugin update` made mid-session moves the installed release while the pointer keeps naming the previous one until the next session starts, and the gate runs the PREVIOUS release's checks against content the CURRENT one generated. Reproduced with two releases installed: v1.81.0's `gen-skills-index.sh --check` reports drift on an `index.md` that v2.0.2 generated and calls up to date. The refusal named the disagreement, so the remedies at hand were `--no-verify` and `WIKI_WORKTREE=0` — disarming the gate over a healthy tree. `scaffold/pre-commit` now compares the release it resolved with the vault's `.engine-version`, prints both, and names the `WIKI_ENGINE=<path>` invocation that gates with the recorded release when it is installed beside the one the pointer names. **Reported, never enforced** — the NOTE cannot change a commit's exit status — and repeated beside a gate failure, where the reader is deciding what to bypass. Adoption is add-only, so `30-vault-git-hooks.sh` reports the missing comparison against a hook a vault already has rather than rewriting it. Proposal: `plugin-data-pointer-lags-a-mid-session-update`. CI asserts the text, the unchanged exit status, the fixture's own precondition, and three controls (records agreeing, explicit `WIKI_ENGINE`, and an engine with no manifest); red against 2.0.2. The version probe is deliberately fail-open and pipefail-safe: the first cut read the manifest as `sed missing-file | head -1`, which returns sed's exit 2 under `pipefail`, and `set -e` then killed the hook BEFORE the lint ran — a gate disarmed by its own diagnostic, caught by the existing plugin-delivery step and now pinned by a control of its own.

## [2.0.2] — 2026-09-20

Patch — the engine's repo page recorded a tag object, not its commit.

### Fixed
- **`update.sh` wrote the annotated tag's own object id as `sources.sha`.** The plugin cache is not a git repo, so the sha comes from `git ls-remote`, which answers in REFNAME order — `refs/tags/vX` sorts before `refs/tags/vX^{}` — and the code took the first line. A tag object is in no branch, so the page could never match `HEAD` again and would read stale forever, with `verify` comparing against a non-commit. The peeled line is now chosen by name, with the unpeeled one as the fallback a lightweight tag needs. Caught recording v2.0.1 in a real vault; CI builds a remote with an ANNOTATED tag and asserts the commit is recorded, red against 2.0.1.

## [2.0.1] — 2026-09-20

Patch — a MAJOR refusal could not be cleared.

### Fixed
- **`update.sh`'s MAJOR guard read the record from canonical while writing to the caller's worktree.** `.engine-version` is tracked content, so a vault that gates canonical commits records a MAJOR migration by hand in a worktree — and the next run read canonical, still saw the old release, and refused again. The refusal also named no way forward. Hit on the first real 1.x → 2.0.0 migration. The guard now reads the record from the tree the caller stands in (falling back to canonical), and the refusal prints the file to record the release in. CI proves both, red against 2.0.0.
- **A release section opening in bold took its title from somewhere else** (was under Unreleased): `release-title.sh` skipped any line starting with `*` as a bullet, so `**Breaking.** …` was passed over and v2.0.0's GitHub Release was titled from a sentence four subsections down. A bullet is now `-` or `*` followed by whitespace.

## [2.0.0] — 2026-09-20

**Breaking.** The plugin is the only delivery. The `engine/` submodule path, the settings.json hooks 1.x adoption wired, and the skill symlinks are gone. Migrate each 1.x vault with "Dropping the vault's submodule" below, **after** every machine that uses it runs the plugin.

### Fixed
- **A `[[link]]` whose page exists could be reported as a dead link.** `has_slug`/`is_external` in `lint-links.sh` and `lint-memory.sh` were `printf … | grep -q` under `set -o pipefail`: `grep -q` exits at the first match and closes the read end, the writer takes EPIPE, and pipefail promotes that to the pipeline's status — so the lookup reported failure exactly when it succeeded early on a long list. It needs the writer still writing, so it fired once the list outgrew the pipe buffer: a vault linted clean on macOS and went red on a Linux runner with 40+ false dead links, on its first CI run. Fixed as the class — a here-string where the producer is a variable, a process substitution where it is a command — across `lint-links.sh`, `lint-memory.sh`, `lint-docs.sh`, `lint.sh`, `lint-summary-volatility.sh`, `vault-worktree.sh`, `vault-boundary.sh`, `ensure-statusline.sh` and `adopt.d/40`. One of those, `lint-docs.sh`'s missing-script check, failed **open**: `grep -q` ended the loop early, so two missing scripts could report as none. CI extracts the shipped predicates and proves the first entry of a 200k-entry list is found, with a control that the pre-fix shape still fails, plus a guard that no such pipe remains in a pipefail script. Reported from a consumer vault (`Proposal: lint-links-pipefail-sigpipe-false-dead-links`).

### Removed
- **Submodule delivery.** `update.sh` no longer advances a pin or re-execs a checked-out copy of itself; the vault-worktree guard no longer lets a gitlink-only commit through canonical; `engine-proposal.sh` no longer defaults to `$VAULT/engine`; the pre-commit template no longer looks in `engine/`; `rag_deps_check.py` no longer names a superproject.
- **`bin/link-skills.sh` and `adopt.d/20-link-skills-submodule.sh`.** The plugin loads the skills as `wiki-engine:<name>`.
- **`adopt.d/10-session-boot-hook.sh` and `bin/ensure-hook.sh`.** The plugin's `hooks/hooks.json` carries SessionStart boot and SessionEnd capture. No adoption step writes `settings.json` or `~/.claude/skills` any more, so apply-adopt's per-surface ephemeral-vault gates and its `--settings` flag are gone with them.
- **The legacy-hook stand-down** (`engine_plugin_enabled`, `engine_superseded_by_plugin`, the `+plugin` adoption marker suffix). There is one delivery, so there is nothing to stand down beside.
- **`bin/skill-sources.sh` and its banner offer.** It cloned skill repos and ran their `bin/link.sh`; skills now arrive as plugins from their own marketplaces.
- **`new-wiki.sh --engine-url` and `--no-link-skills`.**

### Changed
- **`update.sh` records the running release.** It writes `.engine-version`, runs adoption, re-syncs the RAG venv, advances the engine's repo page provenance and regenerates the skills catalog, in the caller's worktree; a gated canonical checkout gets the rerun command instead. It refuses a vault that still has the submodule, a MAJOR difference, and a release older than the vault's record. The repo page's sha comes from the checkout, else `git ls-remote` of the manifest's `repository`.
- **`engine-version.sh` compares the running release with the latest tag on the remote** (`git ls-remote`), since the plugin cache is not a git repo.
- **`wire-machine.sh` wires what the plugin cannot.** It reports a missing plugin (with the two install commands) and a 1.x vault, and gains `--wire-env` (sets `env.WIKI_PATH` in `settings.json`, which reaches hooks, the Bash tool and the status line; a different existing value is left alone) and `--wire-statusline` (the engine status line through the stable pointer, never over a foreign one). `new-wiki.sh` passes both through.
- **`new-wiki.sh` scaffolds without a submodule.** It records the engine's release in `.engine-version` (the base tag, when run from a checkout past one), writes `.github/workflows/gate.yml` from the new `scaffold/vault-gate.yml`, and imports the router through the plugin pointer.
- **`engine-proposal.sh submit` and `status` use `ENGINE_REPO`, else the engine's own tree when it is a git checkout.** `status` now reports the release this machine runs, not a checkout's HEAD.
- **Adoption step 30 warns about a 1.x pre-commit hook** that finds the engine only in `engine/`, which skips the gate on every commit once the submodule is gone.
- **`scaffold/gitignore.tmpl` ignores `/engine/`**, where vault CI checks out the recorded release. Step 40 carries it to existing vaults.
- **Skills:** `update` offers the plugin update, then `update.sh`; `wiki-adopt` starts from the installed plugin and wires with `--wire-env --wire-claude-md --wire-statusline`; `checkpoint`, `wiki-onboard`, `engine-proposal`, `crossover` and `wiki-context` drop the pin wording.

### Added
- **The preflight flags what still needs migrating:** a vault that carries the `engine/` submodule, a `settings.json` hook that still runs `engine/bin/session-boot.sh` or `rag-capture.sh` by path, and a vault with no `.engine-version`.

### Fixed
- **The worktree guard's refusal named `$WIKI/engine/bin/vault-worktree.sh`**, which does not exist in a vault without the submodule; it now names its own path.

### Dropping the vault's submodule

Once per 1.x vault, from one machine, after every machine that uses the vault runs the plugin. Work in a worktree of the vault; the gitlink removal is an ordinary commit there.

1. **Every machine that uses the vault:** install the plugin and restart (`claude plugin marketplace add pleejr/wiki-engine`, `claude plugin install wiki-engine@wiki-engine --scope user`). Delete `settings.json` hook entries that run `engine/bin/session-boot.sh` or `engine/bin/rag-capture.sh` (the banner lists them), and remove `~/.claude/skills/<name>` links into the vault's `engine/skills/`.
2. **Remove the submodule and record the release:**
   ```sh
   git rm engine && rm -f .gitmodules && git rm --cached --ignore-unmatch .gitmodules
   echo v2.0.0 > .engine-version && echo /engine/ >> .gitignore
   ```
3. **Router import:** in the vault's `CLAUDE.md`, replace `@engine/CLAUDE.md` with `@~/.claude/plugins/data/wiki-engine-wiki-engine/engine/CLAUDE.md`.
4. **Pre-commit:** copy the engine's `scaffold/pre-commit` over `.githooks/pre-commit` (adoption never overwrites a hook), keeping any local edits.
5. **CI:** check the recorded tag out into `engine/` — the engine's `scaffold/vault-gate.yml` is a complete workflow.
6. **Status line:** if it named `engine/bin/statusline.sh`, point it at `~/.claude/plugins/data/wiki-engine-wiki-engine/engine/bin/statusline.sh` (`wire-machine.sh --wire-statusline` sets it when none is set).
7. **Commit, integrate, and on each other machine** pull, then run `git submodule deinit -f engine` (or delete the leftover `engine/` checkout) and `rm -rf .git/modules/engine`.
8. **Check:** a new session shows the banner with no `engine submodule` or `legacy engine hooks` warning, each `wiki-engine:` skill is listed once, and a commit in a worktree runs the lint gate.

### Docs
- **README: "Moving a machine to plugin delivery".** The ordered switch-over for an existing machine, the same on either boundary. The README described submodule adoption only, so the plugin path was written down only in USAGE and in one vault's own notes.

## [1.81.0] — 2026-09-18

Minor — a vault on plugin delivery can drop its `engine/` submodule and record the engine release it needs in `.engine-version`. A vault that keeps the submodule is unaffected. See USAGE "Dropping the vault's submodule".

### Added
- **`.engine-version`.** One tag per file; `vault_engine_required` in `bin/plugin-lib.sh` reads it, and ignores it in a vault that still has the submodule. `engine_version_lt` compares releases.
- **The preflight compares the vault's record with the running plugin.** Older plugin: it asks for `claude plugin update`. Different MAJOR: it flags it and changes nothing. Newer plugin: it notes that CI still runs the recorded tag until `update.sh` records the new one.
- **`update.sh` works on a vault without the submodule.** It records the running release in `.engine-version` and runs adoption. The file is tracked content, so it is written in the caller's worktree, and deferred with the command to run when the vault gates canonical commits. It refuses a MAJOR difference, and a plugin older than the record.
- **CI: a vault without the submodule.** One step drives all of the above, with a stand-in engine proving which one the pre-commit ran; proven red against 1.80.0.

### Changed
- **`scaffold/pre-commit` finds the engine without a submodule:** `engine/`, else `$WIKI_ENGINE`, else the boot hook's `${CLAUDE_PLUGIN_DATA}/engine` pointer, found under `~/.claude/plugins/data/wiki-engine-*/`. With none it still skips and says so; CI enforces.

### Fixed
- **The preflight's summary broke on a non-ASCII separator.** Bash read `$run_ver≠` as one variable name and aborted under `set -u`; the new MAJOR line braces its variables.
- **CI's plugin-delivery control only passed off a release tag.** It kept the adoption marker, so adoption re-ran only while the checkout's `git describe` differed from the manifest; on the tagged commit itself it went red. The control now starts unadopted.

## [1.80.0] — 2026-09-18

Minor — the engine also ships as a Claude Code plugin, `wiki-engine@wiki-engine`, beside the vault submodule. Nothing changes for a vault that does not enable it. Adopt with `bin/adopt.sh` or `update.sh`; to switch a machine to plugin delivery, see USAGE "Plugin delivery".

### Added
- **The repo is a plugin and its own marketplace.** `.claude-plugin/plugin.json` names the plugin; `.claude-plugin/marketplace.json` pins it to the release tag, so a consumer receives a tagged tree, never a branch head. `hooks/hooks.json` carries the SessionStart boot and the SessionEnd capture that adoption and hand-wiring used to put in `settings.json`.
- **`bin/plugin-lib.sh`** answers the questions that keep the two delivery paths from both acting: is the plugin enabled (read from user settings, never inferred from where a file sits), was this script started by the plugin, and which release this tree is when it is a plugin cache rather than a git checkout.
- **CI: plugin delivery acts once.** One step drives a non-git plugin copy, a legacy settings hook beside it, a switch back off at the same version, and a machine that never enabled the plugin, and names each check it fails.
- **`lint-docs.sh` sections 10 and 11.** A skill body must reach engine scripts as `${CLAUDE_SKILL_DIR}/../../bin/<name>`, and every script it names must exist; the old `$WIKI_PATH/engine/bin/` form is refused because it exists only under the submodule. The plugin manifest's version, the marketplace entry's version and ref, and the newest CHANGELOG release must name one release, and every `hooks/hooks.json` command must name an executable script and state a timeout.

### Changed
- **Skill bodies resolve the engine through their own directory.** `${CLAUDE_SKILL_DIR}` is substituted under both deliveries, and `../../bin/` from it resolves physically to the engine that delivered the skill: the vault's pinned submodule through a symlink, the plugin cache under the plugin.
- **A legacy settings hook stays silent beside the enabled plugin.** `session-boot.sh` and `rag-capture.sh` exit quietly when the plugin is enabled and they were not started by it, so a machine mid-switch boots and captures once. `ensure-hook.sh` stays add-only, so step 10 names the redundant `settings.json` entry instead of deleting it.
- **Adoption stands down where the plugin takes over.** With the plugin enabled, step 10 no longer adds the SessionStart hook, and step 20 removes the skill symlinks it made into an engine's `skills/` (a link to anything else, or a real directory, is left alone), since the plugin provides those skills as `wiki-engine:<name>`. The adoption marker records the manifest's version for the tree the plugin runs from, and carries `+plugin` while the plugin is enabled, so switching delivery either way re-runs the steps that owe the hook and the links back.
- **The banner and the version preflight report the running plugin**, and name the vault's submodule pin when it differs, because the vault's pre-commit gate and CI still run that copy.
- **Under the plugin, boot keeps `${CLAUDE_PLUGIN_DATA}/engine` pointing at the running engine.** `${CLAUDE_PLUGIN_ROOT}` moves on every plugin update; anything outside Claude Code that needs the engine reads this link.

### Fixed
- **A throwaway vault could wire itself into a live machine's settings when `CLAUDE_CONFIG_DIR` was set.** `apply-adopt.sh`, `ensure-hook.sh` and `ensure-statusline.sh` defaulted to `$HOME/.claude/settings.json`, while the ephemeral-vault guard treated `$CLAUDE_CONFIG_DIR/settings.json` as the real file, judged the write redirected, and let it through. Found in a real session: a scratch vault's SessionStart hook landed in the operator's settings. All three now default to the file Claude Code reads, `${CLAUDE_CONFIG_DIR:-~/.claude}/settings.json`; a CI step drives all three with the variable set.
- **The plugin's version flipped with where it ran from.** `engine_release` asked `git describe` first, so a plugin served by a directory marketplace — a git checkout — stamped `v1.79.1-3-g<sha>+plugin` while its cache copy of the same release stamped `v1.80.0+plugin`, and each switch re-ran adoption. The tree the plugin runs from now reads the manifest's version, checkout or not; a submodule still reports `git describe`. CI runs the plugin from the checkout and requires the manifest version in the marker.

## [1.79.1] — 2026-09-03

Patch — `lint-memory.sh` infers a retired note's successor from the record before warning that none is declared. Adopt with `bin/adopt.sh` or `update.sh`.

### Changed
- **A `status: superseded` note with no `superseded_by:` is searched before it is warned about.** v1.78.0 shipped the missing-successor case as a warning, leaving *error by default* as an open decision; the operator chose a third shape — find the successor, and warn only when it cannot be found. The search is deterministic and keyed on **supersession wording next to the link**, in either direction: a `[[link]]` that follows *superseded / replaced / retracted / absorbed / folded / merged (by / into / in favour of)* within forty characters in the retired note's own body, or a memory note whose body says it *supersedes / replaces / absorbs / folds in / retires* `[[this]]`. Exactly one distinct candidate that resolves to a page satisfies the check and is reported as inferred, with the exact `superseded_by:` line to add; none, two, or one that resolves to nothing still warns, naming what it found. CI asserts the three near-misses that make this safe: an ordinary link on the retired note is not promoted to a forward pointer (the proposal's own objection to auto-inserting the first link, honoured), two candidates are named and neither chosen, and a named successor that is no page does not pass. The engine-dev vault has no superseded notes, so it adopts unchanged.

## [1.79.0] — 2026-09-03

Minor — the `log.md` entry rule is stated once as what is practised, measured by `lint-log.sh` (warn-first), and the file gets a size story: `rotate-log.sh` moves whole quarters into `log/` byte for byte. Adopt with `bin/adopt.sh` or `update.sh`. **An upgrading vault should expect warnings equal to its count of entries over 400 words, entries linking nothing, and header-date inversions** (54 on the engine-dev vault: 33 / 20 / 1); they fail only under `lint.sh --strict`.

### Changed
- **The rule is one dated ENTRY per session, not one dated line.** `checkpoint`, `skill-candidates` and the scaffold template all said "one dated line"; `SCHEMA.md` said nothing; nothing measured it, and measured on two vaults the compliance was 2% (443 entries, median 331 words) and 0% (242 entries, median 222). A rule obeyed by 2% of its population was never in force, and every checkpoint had decided the shape afresh — the same signal the engine read as *the rule is not the mechanism* when it built `prove-the-test-can-fail`. The shape is now `- **YYYY-MM-DD** — …` or `- **YYYY-MM-DD (tag)** — …`, one physical line, linking the notes the session distilled, under a word cap; `SCHEMA.md`, `checkpoint` §1 and `skill-candidates` state it the same way, and `skill-candidates`' log query reads `log/*.md` too.

### Added
- **`bin/lint-log.sh` — `lint.sh` section 13.** Errors on a top-level bullet outside the template shape; warns on an entry over `LOG_ENTRY_WARN_WORDS`, on an entry with no `[[wikilink]]`, and on a header date earlier than the entry above it; `--strict` fails. **The cap defaults to 400, chosen from the measured distribution rather than taste**: the engine-dev vault's 90th percentile was 435 and the reporting vault's median 331, so an ordinary entry passes and only the narrative long tail is named. Only the header date is read — a date inside the prose is what a narrative contains, and CI asserts that an older date in an entry's text is not an inversion while a header inversion is named. Runs under `LC_ALL=C`: a locale-aware `awk` aborted on a byte in a real log and reported *0 entries*, which is the truncated-report-reads-as-clean shape this engine has fixed before.
- **`bin/rotate-log.sh [--dry-run]`** — moves entries whose *header date* is older than the current quarter into `log/<YYYY>-Q<n>.md` (created with a one-line title), leaves one pointer line under `# Log` that is rewritten rather than appended, and never alters entry text. Keyed on the date and never on position, because the file is not chronological — concurrent sessions each append in their own worktree and reconcile by merge (the reporting vault opened with 38 entries newest-first, then oldest-first with four inversions) — so a positional rule would archive the wrong entries on exactly the vaults the worktree tooling serves. Idempotent: a second run moves nothing and changes no byte. The two on-disk contracts it carries were checked by reading, not by the report: `log.md` stays at that path because `skill-candidates`, `wiki-context`, the chunker's own comment and `lint-links.sh`'s exclusion all name it literally, and `log/` is walked by `rag-build.sh` (skip rule: `engine` plus any dot-prefixed segment). CI rotates a three-quarter fixture written out of order, asserts the archived-plus-remaining entry set is byte-identical to the original, that a second run is a no-op, and that a string existing only in a rotated entry is in the index after `rag-build`. `LOG_TODAY=YYYY-MM-DD` sets what today is, so a fixture can age itself. On the engine-dev vault every entry is in the current quarter, so its first rotation is the next one.
- **`rag_chunk.py`'s `LIST_PACK` comment names the corpus and the date it was measured** — and was re-measured rather than moved: the same vault at 242 entries has a median of 1,505 characters against the 1,475 the constant was tuned on, so the constant still describes its corpus. The reporting vault's ~2,400 median is the tuning drifting with the file's growth, which rotation bounds. **The constant is not resized** — the report itself says a median is not a recall measurement and asks for one first; none has been run. `Proposal: log-rotation-and-entry-shape`

## [1.78.1] — 2026-09-03

Patch — both pinned RAG embedder deps `doctor.sh` was reporting advance, one per commit, verified by install *and* embed across the whole supported Python range against a baseline measured before either pin moved. Adopt with `bin/adopt.sh` or `update.sh`; `update.sh` re-syncs the vault's `.rag/venv` to the new pins automatically.

### Changed
- **`scaffold/rag-requirements.txt` bumps two pins**, one per commit so a bad bump stays bisectable: `huggingface_hub==1.30.0` (was `1.29.0`) and `tokenizers==0.23.2` (was `0.23.1`). Both were released to PyPI on 2026-09-03 — hours old when `doctor.sh` reported them at the end of the drain that shipped v1.73.5 through v1.78.0 — so this is fresh drift rather than a missed report, filed from the consuming vault through the queue, which is the route `doctor.sh` prints for a pin a consumer cannot change locally.
  - **Measured before either pin changed, nine venvs.** Fresh `uv` venvs on 3.12.13, 3.13.14 and 3.14.6 installed the file's *current* set and embedded three known texts through `bge-base` (the baseline), then the same three interpreters installed the set with only `huggingface_hub` advanced, and again with only `tokenizers` advanced. `pip check` clean on all nine; 768 dimensions with every component non-zero on all nine; and **every bumped vector is bit-identical to its baseline** on every interpreter — cosine 1.0000000, max component delta 0.0, on all three texts. The baseline agrees across interpreters too (3.12 vs 3.14, delta 0.0), so the comparison is not confounded by the interpreter. An existing `.rag` index stays valid; no reindex is implied. `Proposal: bump-pinned-huggingface-hub-1-30-0`
  - **`tokenizers` is the compiled pin, and it was checked rather than assumed** — a tokenizer change *can* alter the token ids an embedding is computed from, which is a different hazard from `onnxruntime`'s kernels perturbing the floats. `0.23.2` ships `cp310-abi3` wheels (stable ABI: one wheel per platform covers 3.10 through 3.14) for macOS, manylinux, musllinux and Windows, so nobody in the supported range builds from source. The Dependabot-for-pip alternative stays unbuilt for the reason every prior bump gave: it needs a decision about who reviews a machine-opened bump against an embedder whose output must stay comparable. `Proposal: bump-pinned-tokenizers-0-23-2`

## [1.78.0] — 2026-09-03

Minor — memory notes gain a documented lifecycle: `status: current|superseded`, a `superseded_by:` successor field the lint follows, and a checked `created:`. Adopt with `bin/adopt.sh` or `update.sh`. **An upgrading vault should expect N new warnings, where N is its count of `status: superseded` notes with no `superseded_by:`** (47 on the reporting vault, 0 on the engine-dev vault); they fail only under `lint.sh --strict`.

### Added
- **`SCHEMA.md` states the memory-node `status:` vocabulary** — `current | superseded` — beside the project-page one. `superseded` was the one memory value the engine acted on (`lint-memory.sh` exempts it from the index-drift warning) and defined nowhere, so the only way to learn the value that changed lint behaviour was to read the lint.
- **`superseded_by: <slug>` — one slug, the successor.** A superseded note is otherwise a dead end for a script and, because the drift exemption lets it leave the map, for a reader too: reachable only by stale inbound links and silent about where to go. `lint-memory.sh` now **errors** on a `superseded_by:` that names no page in this vault (a forwarding pointer to nothing reads as a resolved redirect — presence-only is the natural implementation and CI's near-miss rejects it), **errors** on a list (a note superseded by three has no unambiguous forward target; a fan-out points at a hub page), **warns** on `status: superseded` with no successor, and **warns** on a successor field with any other status. A slug in the external-refs file does not satisfy the resolve check — forwarding a reader to a page the vault does not contain is the failure the field exists to prevent. **No `supersedes:`**: the inverse is derivable, and a hand-kept inverse drifts — the same failure that produced `engine-proposal.sh status`.
- **`created:` is checked** — a warning when missing, matching `updated:`'s severity rather than inventing a third. `skill-candidates` counts recurrence by it, so a note without it was invisible to that pass while the only note lint passed it clean. CI asserts one warning and an unchanged exit, and that a note missing both fields draws two.

### Changed
- **The missing-successor case is a warning, not the error the report specified — the one deviation, for a technical reason.** An error there is a frontmatter-schema change that needs a migration a consumer must run by hand (the report's own (e) sizes it at N failures, 47 on the reporting vault), which is this CHANGELOG's definition of a MAJOR bump and the drain loop's stop condition; shipping it as an error inside a MINOR would fail that vault's pre-commit gate on 47 pages unrelated to the commit. Warn-first with `--strict` to promote is the engine's existing pattern for exactly this shape, and `lint.sh --strict` reaches it. Whether to promote it to an error by default — a MAJOR — is recorded as an open decision for the maintainer, not decided here. `Proposal: memory-note-lifecycle-fields`

## [1.77.0] — 2026-09-03

Minor — the two always-loaded surfaces get a measurement: `lint-index-hooks.sh` (index.md hooks) and `lint-always-on.sh` (the vault `CLAUDE.md`, against a budget the vault declares), both wired into `lint.sh`; `lint-summary-volatility.sh` gains a word cap. All warn-first. Adopt with `bin/adopt.sh` or `update.sh`.

### Added
- **`bin/lint-index-hooks.sh` — an `index.md` hook is one clause.** For every `- [[slug]] — text` line outside the generated Projects/Skills blocks it warns over `INDEX_HOOK_WARN_WORDS` (default 25) words and on an inlined `YYYY-MM` date, naming the line, the count and the slug; `--strict` fails. The map is loaded on every turn of every session, so a hook's length is paid by every reader forever while it is written once by a session holding the note's evidence — inlining a date or a count is locally natural and cumulatively expensive. Measured on the reporting vault: 567 hooks, 361 over 25 words, 31 dated, the longest 164; on the engine-dev vault at adoption, 169 hooks, 138 over, 12 dated. **It reports and never rewrites**: a hook is prose, and a clause that exists only in the hook is a fact a truncation would lose. Only `index.md` is read — a date belongs *in* the note, so the note is never opened, and CI asserts that a dated note body produces no finding.
- **`bin/lint-always-on.sh` — the vault `CLAUDE.md`, measured per `##` section.** Prints each section's word count (imports excluded; the preamble as its own row) and fails a section over `always_on_budget_words`, read from the existing vault seam `.wiki-gates.conf` — the same `key = value` file `lint.sh` check 10 composes, chosen over a new file because the seam already exists and is already resolved through `resolve_seam_file` from a worktree. **No engine default**: the right budget is a consumer decision, so absent a declaration it reports and passes — a measurement, not a verdict. One vault had frozen its budget in prose and re-measured it by hand three times; that is the work this does for free.
- **`lint.sh` sections 11 and 12** run both, so a vault gets them on its next pin bump with no per-vault wiring; `lint.sh --strict` now reaches `lint-summary-volatility` and `lint-index-hooks` as well as the memory and link lints. `SCHEMA.md` states the hook rule beside the existing `summary:` rule.

### Changed
- **`lint-summary-volatility.sh` warns on a summary over `SUMMARY_MAX_WORDS` (default 25) — on `done` pages too.** `summary:` is identity, and identity does not freeze differently by status; the marker check's `done` skip stands (a frozen state claim is not a false claim), but a 54-word summary passed here regardless of status because the script measured markers and never length. **Warn rather than error, and that is the one deviation from the report**, for a technical reason: the length finding is not ratcheted through the adoption baseline, and 38 of 63 summaries on the engine-dev vault are over 25 words — an error tier would redden the pre-commit gate on arrival for pages unrelated to the commit, which is the bypass-teaching shape the same report warns against for the hook lint. `--strict` promotes it. CI asserts the done page is warned about by length, `--strict` fails it, and a 25-word summary is not flagged. `Proposal: lints-for-always-loaded-surfaces`

## [1.76.0] — 2026-09-03

Minor — `checkpoint`'s accepted mining offer starts the host's native subagent first and falls back to the per-machine adapter; `skill-candidates` states which half is subagent-safe and which needs the operator. Adopt with `bin/adopt.sh` or `update.sh`.

### Changed
- **Accepting the mining offer produces the report in the same session on a machine with no adapter.** `checkpoint` §6 ran `spawn-session.sh`, which needs a per-machine adapter at `~/.claude/spawn-session`; a freshly wired machine has none, so every accept landed on the printed by-hand fallback — the default experience, not the edge case. The accept branch now starts the host's native subagent (fresh, or a fork inheriting the session) with a read-only prompt — *return the ranked candidate report; ask no questions; write nothing* — and the offering session then runs `skill-candidates` §6a–§7 itself. That shape satisfies the Hard safety rule on its own: started by an explicit accept, one agent, terminates and returns text. `spawn-session.sh` stays as the fallback for a host with no native subagent tool, or when the operator wants a separate *interactive* session; its adapter contract and its fail-closed behaviour (exit 0 with no handle is treated as not started) are unchanged and still under CI.
  - **The split follows a measurement, re-taken here rather than trusted from the report.** A subagent started on this host lists `Agent, Artifact, Bash, Edit, Read, Skill, ToolSearch, Write` — no interactive question facility — so the develop/discard/defer questions cannot run inside it. `skill-candidates` now says so: §1–§6 are read-only and subagent-safe, §6a–§7 need the operator and a worktree (taken at the start of the verdict half), and a host whose subagents *can* ask may run the whole pass there. A report returned to the offering session is data flowing back, not an invocation edge into `checkpoint`; the two skills still call nothing.
  - **§6 is 150 words** (was ~600): the offer, the two outcomes, the one-line why-here, and the one-clause hook rule. The four paragraphs re-arguing why offering is not calling and why the graph has no return edge are gone — the recursion question is settled by the always-loaded `engine/CLAUDE.md`, and the return edge is now a report. The alternatives declined: adapter-only (the fallback was the common case), letting the subagent record verdicts (it cannot ask, and recording without asking settles candidates the skill must never settle), and running the pass inline (decided against by `decouple-skill-mining-from-checkpoint`). `Proposal: checkpoint-mining-offer-can-use-native-agent`

## [1.75.0] — 2026-09-03

Minor — four skill bodies carry their rules rather than their design history, every skill states the Hard safety rule in one line, `wiki-context` no longer re-runs the engine-freshness check the banner already made, and `lint-docs.sh` gains a check that a `references/` file is actually linked. Adopt with `bin/adopt.sh` or `update.sh`.

### Changed
- **`engine-proposal` 4192 → 1798 words, `skill-candidates` 3366 → 1790, `checkpoint` 2607 → 1493, `prove-the-test-can-fail` 1370 → 1301.** Every skill body is loaded in full on every invocation, so restatement and history were a per-invocation tax — and in one case a wrong instruction: `engine-proposal` §5a still described presenting a block to paste, a channel the same file said was retired. §5a is gone; §5 keeps one sentence (`stash` is retired and warns; the block is now the file content of `proposals/<slug>.md`).
  - **What moved, and where to.** `engine-proposal`'s two worked defect-report examples and the "read your own Expected against your own fix" history are in `references/defect-report.md`; §6's four-claims table, three failure modes of a defect report, review checklist, `Proposal:` placement history and diff-review gate are in `references/intake.md` — both **verbatim**, both linked from the body, so nothing was lost and the intake pass still has its method one link away. What stayed is the load-bearing part: the five defect-report bullet headers, the failure-shape definitions, both block templates, the `submit`/`push`/`status`/`queue` commands, the outcome frontmatter shape, and the two hard rules (never hand-edit `PROPOSALS.md`; never rename the slug).
  - **`skill-candidates`** keeps verbatim the frontmatter mode query, the bar, the evidence queries, the four candidate shapes, the overlap grep, the report block, the batch-never-truncate fact and the verdict-note shape; the five statements of "this skill invokes nothing", the four of "why a bare grep is wrong" and the three of "recommend; never decide" are each one clause, and Rules are five one-liners. **`checkpoint`** §0 is the command list with exit codes, the stage-explicit-paths rule, the carve-out stated once, and run-engine-tooling-from-canonical; §3 is the three-state confirm rule plus the `_(pruned <date>: …)_` marker convention; §6 is trimmed to the offer, the two outcomes and the one-clause why-here (its mechanism is unchanged and is the subject of a separate open proposal). **`prove-the-test-can-fail`** states the four-releases history as one clause, drops the release tags from the near-miss shapes, and no longer names `lesson-…` note slugs that exist only in one consumer vault — they were backticked, not wikilinked, so no link checker could have seen them.
- **The Hard safety rule is stated once, in `CLAUDE.md`, and each skill's Rules carry one line pointing at it.** Nine restatements across seven files, four of them re-telling the incident with its source name, are now *In-session, on demand; never from a lifecycle hook (engine `CLAUDE.md`, Hard safety rule)*. The rule's authority is the always-loaded file every vault imports; nine copies made the canonical one harder to find, and the incident's source name is consumer history that does not belong in nine places. `grep -li fork-bomb skills/*/SKILL.md` is empty.
- **`wiki-context` no longer runs `engine-version.sh`.** `session-boot.sh` → `session-preflight.sh` already runs the same check at SessionStart with no model involved and delivers a banner, and the `update` skill owns the offer-then-update flow — three surfaces offered the same bump, and this one cost a network round trip per invocation for information the banner had shown. Step 0 is replaced by one line naming the banner and the `update` skill; `SCHEMA.md` and `USAGE.md` now name the hook, not `wiki-context`, as what runs the check.

### Added
- **`lint-docs.sh` check 9 — every `skills/<s>/references/*.md` is linked from that skill's `SKILL.md`.** A reference file is loaded only when the body points at it, so content moved there to slim a body has otherwise silently left the skill, and nothing reports it. Matched as the path `references/<name>` in prose or a markdown link; a mention inside a code fence is a quoted example and does not count — CI asserts both directions on a fixture, and the existing Expected-versus-fix rewording fixture is what found the first version wrong (it rewrote the one bullet carrying the link, which is exactly the accident the check exists to catch, so the link now lives on its own line). `Proposal: skill-bodies-carry-design-history`

## [1.74.1] — 2026-09-03

Patch — the engine's own docs, script headers and skill commands describe what the code does, name no consumer, and resolve from any directory a skill runs in. Adopt with `bin/adopt.sh` or `update.sh`.

### Fixed
- **`SCHEMA.md` no longer enumerates a stale subset of skills, and documents only frontmatter a script reads.** Its Skills section listed four skills while `skills/` held twelve; it now points at the generated catalog in the vault's `index.md` and names the three families (vault lifecycle · engine-dev loop · verification). It also said the catalog scan reads `used_by` — a field every `SKILL.md` wrote and nothing read. The field is **dropped** from `SCHEMA.md` and all twelve frontmatters rather than rendered: the catalog line has no "used by" concept, and a field written by convention and read by nothing is exactly the kind of statement this section could not be checked against. Consumer catalogs are unchanged (`gen-skills-index.sh` never read it).
- **The `rag-capture.sh` design narrative moved out of `SCHEMA.md`** — ~1500 words of behaviour history in a file one link away from every session. `SCHEMA.md` keeps the load-bearing clauses: the hook snippet, that the `timeout` is load-bearing, that a non-vault target is refused by name, and that the buffer is git-ignored per-machine state. The narrative lives **verbatim** in `USAGE.md § Auto-capture in detail`, so nothing was lost in the move; the script's own header carries the operational summary.
- **Seven consumer identifiers in five live engine files are gone.** A human given name as the `by:` example in `SCHEMA.md`, `bin/verify-status.sh` and `skills/verify/SKILL.md` (now `<human-id>`); a consumer vault and one of its projects named in `bin/lint.sh`'s header (now the generic reason — a gate held at zero has no backlog to normalize); a consumer repo slug as `SCHEMA.md`'s example wikilink and as `verify`'s worked example, whose deployment objects it named (the example is now generic and keeps its one point: *fresh, yet wrong*). `bin/lint.sh` states the engine's own rule — it names no consumer's strings — and the repository is public. The boundary scan could not have caught these: its needles are derived from the *consumer* vault (directory name, remote slugs, git identity), and a given name is derivable from none of them. The report's first-draft remedy — teach the scan the first token of `user.name` — was falsified by the reporter before filing and is not built; the alternative they left open, a static denylist in `lint-docs.sh`, is **declined** for a technical reason: the denylist file would itself carry the identifiers into the public repository it exists to keep them out of.
- **Five skill commands used a bare `engine/bin/<tool>` path** that resolves only from the vault root: `verify` steps 1 and 6, `wiki-onboard` steps 5 and 6, `checkpoint` §6. `verify` runs against a repo clone under `$UPKEEP_REPOS_ROOT`, and `checkpoint` §0 says engine tooling runs from canonical because the submodule is absent in a session worktree — exactly where a bare path resolves to nothing. All five are now `$WIKI_PATH/engine/bin/…`; the five prose mentions the same grep returns were read and left alone, as the report said to. `SCHEMA.md` now states the rule.
- **`bin/engine-proposal.sh`'s header lists the verbs its dispatch accepts.** It documented `scan | stash | status`; the dispatch accepts six, and the two it omitted — `submit` and `push` — are the two that publish. `stash` is marked retired where it is listed.
- **`shellcheck -S warning` is clean across `bin/` and `adopt.d/`, and CI now runs it.** Ten warnings in five scripts as reported, plus seven in `adopt.d/` the report did not measure: `new-wiki.sh`'s `PUSH` was set in two branches and read nowhere (the push keys on `REMOTE_URL` / `CREATE_REMOTE`) — removed, not wired, since the push step already exists; `engine-proposal.sh`'s `f` was an array in one function and a string in another (renamed), a `local x="$(…)"` masked its subshell status (split), and a `local fm_get` declared a variable where only the function was used (dropped); the intentional `"~/"*` literal-tilde matches and the intentional word-splitting of `vault_grep_excludes` carry directives *with their reason*; `adopt.d/` sources `$ADOPT_LIB` through a variable (a `source=` directive) and one `sed` expanded `$old[` where `${old}[` was meant. `bash -n` was already in CI and proves only that the scripts parse. `Proposal: schema-and-catalog-drift`

## [1.74.0] — 2026-09-03

Minor — every skill description now fits inside the host router's ~1536-character cut, and `lint-docs.sh` gains a check so none can cross it again. Adopt with `bin/adopt.sh` or `update.sh`.

### Changed
- **Three skill descriptions rewritten under the cut: `engine-proposal` (2446 → 1358 characters), `skill-candidates` (1982 → 1335), `prove-the-test-can-fail` (1845 → 1277).** The host presents each description to its routing step truncated at roughly 1536 characters, and the description's shape is what/when, `Triggers:`, then `Distinct from` and `NOT for` — so the clauses that fell past the cut were exactly the exclusions. For `engine-proposal` and `skill-candidates` every exclusion clause was unseen; for `prove-the-test-can-fail` the `NOT for` was. Each skill kept routing on its positive triggers while the rules that hand a case to a sibling (`crossover`, `checkpoint`, `drain`) silently stopped applying — fail-open, with nothing to say why a skill fired on a case its own description assigns elsewhere.
  - **The reporter's drafts were taken as written.** Each keeps what/when, the commands that matter, an explicit `Triggers:` line, `Distinct from` and `NOT for`, and moves rationale to the body. Four `engine-proposal` trigger phrases were dropped in the rewrite ("here is a HANDOFF block", "the engine is broken here", "what happened to the proposal I sent", "is that engine proposal still open"); the engine has no trigger-eval set to score them against, and the routing surface the drafts keep names the same situations in fewer words. Consumers' `index.md` catalogs are unaffected: all three skills carry a `summary:`, which is what `gen-skills-index.sh` renders.

### Added
- **`lint-docs.sh` check 8 — a description over 1500 characters fails the build; over 1400 warns.** Measured against the *value* (the `description: ` prefix stripped), because measuring the raw line shifts every number by 13 and two correct measurements then read as a disagreement. The error tier sits a margin under the cut; the warning tier names a description creeping toward it before it crosses, and CI asserts that a 1450-character description is warned about *and passes* — an error at 1400 would have been one more always-red gate. The check does not shorten anything: which clauses survive is the author's call. Proven red against the three descriptions as shipped in v1.73.6, and CI drives it red on a padded fixture with the length named. `Proposal: skills-descriptions-exceed-router-cut`

## [1.73.6] — 2026-09-03

Patch — `vault-worktree.sh ensure`'s staleness warning reads both counts before printing a remedy, so following it never detaches a session branch from `origin/<main>`. Adopt with `bin/adopt.sh` or `update.sh`.

### Fixed
- **The ahead-warning's remedy is now correct for the state it measured.** `warn_if_local_main_ahead` computed exactly one count — commits canonical `<main>` holds that the fresh branch lacks — and printed `git -C <worktree> rebase <main>` unconditionally. That command is right while `<main>` *contains* `origin/<main>`. When `<main>` is **also behind** the remote (another session's unpushed commit here, merges landed on the remote since), the same command detaches the branch from `origin/<main>`: its push is refused as non-fast-forward and `integrate` refuses too — correctly, since fast-forwarding `<main>` to a branch that no longer contains `origin/<main>` would discard remote history. Observed live at 1 ahead / 1 behind, the printed command followed to the letter.
  - **The right sentence already existed in this file, on the wrong surface.** `integrate`'s refusal says *reconcile canonical first (rebase `<main>` onto `origin/<main>`)*, and its comment explains why rebasing the *branch* onto `origin/<main>` is not the fix either: the local ref has to move, or the fast-forward refuses. That surface is reached only after the damage; `ensure` speaks first, so it now says the same thing — and prints the two commands, local ref first, branch second. The wrong command is deliberately not printed even inside a warning: a reader scanning for something to paste takes the first `git` they see.
  - **Ahead-only keeps today's one-line remedy, and CI asserts it as the near-miss.** A fix keyed on "canonical differs from origin" would print the heavier divergence remedy on every ordinary commit-now-push-later session, which is how a correct warning becomes one nobody reads. The reporter's contained shape — a second `behind_count` and a branch on it — was taken; the raised-not-proposed alternative of refusing to hand back a worktree while canonical is divergent was declined: `ensure` is the first thing a session runs, and a refusal there blocks work on a condition the session did not create, while the warn-and-name path leaves nothing unrecoverable.
  - **Pinned by running the commands the warning prints, not by matching its wording.** The step stages the ahead-and-behind state (asserting the fixture is 1/1 before testing anything), extracts every `git -C …` line the warning emits, runs them in order, then requires the branch to be a descendant of both `origin/<main>` and local `<main>` and `integrate` to succeed. All six new assertions were red against the previous script. `Proposal: worktree-staleness-warning-omits-the-behind-case`

## [1.73.5] — 2026-09-03

Patch — `lint.sh`'s soft-wrap gate no longer refuses a commit over `raw/`, and its closing verdict names the sections that failed. Adopt with `bin/adopt.sh` or `update.sh`.

### Fixed
- **A file the vault ignores no longer gates a commit to the vault.** The soft-wrap section ran `reflow.sh --check` over the *unpruned* `vault_pages` walk, while every other content-node check in the same script prunes `raw/` — so one hard-wrapped `_(pruned …)_` marker in the git-ignored `raw/sessions` buffer, a file that cannot be staged, cannot enter the commit and cannot reach another machine, refused a submodule-pointer-only commit of unrelated tracked content. The remedy on offer in that state was `--no-verify`, which is the shape that teaches the bypass. The section now reads `vault_pages "$WIKI" raw`, the population `verify-status.sh` already used.
  - **The whole of `raw/` is exempt, not just the ignored buffer**, and that is the design decision rather than the reporter's narrower option of skipping git-ignored files: `raw/articles`, `raw/papers` and `raw/transcripts` are *tracked* verbatim sources, and a hard wrap in a transcript is the source's shape, not drift — reflowing it would be corruption. The convention `reflow.sh` enforces is, by its own header, a rendering rule for prose the vault authored. The frontmatter-properties check keeps its unpruned population deliberately: an inline wikilink property is an Obsidian footgun on any page it renders, `raw/` pages carry engine-written frontmatter, and the capture buffer carries none.
  - **Reproduced at HEAD before anything moved**, in a scaffolded fixture: `reflow.sh --check` exits 1 on the buffer alone, `git check-ignore` confirms it ignored, and `lint.sh` printed `would reflow:` for it while link integrity reported `0 content-node page(s)` in the same run. CI pins it with three assertions, and the two controls are the ones that matter: a hard-wrapped tracked `raw/transcripts` file passes, and a hard-wrapped `notes/` page is still refused — so a fix that widened the exemption to the whole vault fails the step. All three were proven red against the previous `lint.sh`.
- **`lint: FAILURES above` now says which sections failed** — `lint: FAILURES above — in: soft-wrap`. The verdict is read at the bottom of ~500 lines of passing output, and in the reported run the one `would reflow:` line sat 130 lines above it, directly under 50 stub *warnings* from link integrity that read as the failure. Every check now reports through one `fail` helper that records its section; the near-miss control asserts the section name appears on the verdict line. Nothing parsed the old string. `Proposal: soft-wrap-lint-covers-the-ignored-raw-sessions-buffer`

## [1.73.4] — 2026-09-02

Patch — the one pinned RAG embedder dep `doctor.sh` was reporting advances, verified by install *and* embed across the whole supported Python range against a baseline measured before the bump. Adopt with `bin/adopt.sh` or `update.sh`; `update.sh` re-syncs the vault's `.rag/venv` to the new pin automatically.

### Changed
- **`scaffold/rag-requirements.txt` pins `huggingface_hub==1.29.0`** (was `1.28.0`), one pin in one commit so a bad bump stays bisectable. Released to PyPI on 2026-08-27, five days after v1.73.3, so this is fresh drift rather than a missed report — and the same shape as the three prior bumps to this pin: a pure-Python `py3-none-any` wheel with `requires_python >=3.10.0`, inside `fastembed==0.8.0`'s `huggingface-hub<2.0,>=0.20` range, so the compiled-wheel-lag hazard governing this file's other pins does not apply.
  - **Measured before it was changed.** Fresh `uv` venvs on 3.12.13, 3.13.14 and 3.14.6 first installed the file's *current* set and embedded a known text through `bge-base`, so the comparison existed before anything moved; then the same three interpreters installed the set with only this pin advanced. `pip check` clean on all six venvs, 768 dimensions and every component non-zero on all six, and the 1.29.0 vector is **bit-identical** to the 1.28.0 baseline on every interpreter — cosine 1.0, max component delta 0.0. An existing `.rag` index stays valid; no reindex is implied.
  - **The proposal was filed from the consuming vault's own `doctor.sh` finding**, through the queue, by the drain loop that then intook it — the route `doctor.sh` prints for a pin a consumer cannot change locally. It arrived with the whole range already covered, which is what the two prior reports flagged as their gap. `Proposal: bump-pinned-huggingface-hub-1-29-0`

## [1.73.3] — 2026-08-22

Patch — a transcript pointer no longer counts as a reason to file a block, so v1.65.0's content-free suppression actually runs on machines that record transcript paths. Adopt with `bin/adopt.sh` or `update.sh`.

### Fixed
- **`rag-capture.sh`: the transcript pointer augments a block, it does not justify one.** `[ "${RAG_CAPTURE_TRANSCRIPT_PATH:-0}" = "1" ] && [ -n "$TRANSCRIPT" ] && substantive=1` set the flag with no reference to whether the block carried any content — and the SessionEnd hook supplies a transcript path on *every* session — so on any machine running with the flag on, the emptiness gate below it was unreachable. v1.65.0 was not weakened there; it was **inert**, and silently, because a suppression that never fires and one that has nothing to suppress both print nothing.
  - **Reported from a consuming vault with the numbers the release was written against.** One afternoon of an eval harness fanning out one headless one-shot per query left **90 content-free blocks** in a buffer that had held one, every block reading `(no repo activity found)` from a throwaway fixture directory. That is the same shape v1.65.0 measured at 65-of-79 blocks in 21 minutes, and the same dilution that put 144 chunks — 9.4% of one vault's whole index — into recall from a single day.
  - **Reproduced by a controlled A/B, not by re-reading the code**: same fixture directory, same command, only the environment variable differing. Flag on appends the block; flag off prints `nothing to append — no repo activity found` and leaves the buffer untouched. Run at the reporter's pinned v1.73.2 and again at `HEAD`, because a defect can be fixed incidentally and stay open on paper.
  - **v1.65.0's own gate was green the entire time, and that is the more useful finding.** Every case in *"A capture carrying nothing appends nothing, and says so"* ran with `RAG_CAPTURE_TRANSCRIPT_PATH` unset, so the step measured only the population that never had the bug — a correctly-formed check over the wrong set, which produces output identical to a passing one. The step now runs its no-repo and its real-work cases **with the flag on** as well; both new assertions were proven red against the previous code, and the second is the near-miss control, requiring a block that *is* filed to still carry its pointer so a fix that simply dropped pointers cannot pass.
  - **`--note` still forces a block**, which is the escape hatch the suppression message already advertises, and it is now the only one. The open question the report left to intake — whether a fanned-out one-shot that genuinely did something should be able to file on the strength of a transcript alone — is decided **no**: attribution rides with content or is requested explicitly. `Proposal: transcript-pointer-defeats-content-free-suppression`

## [1.73.2] — 2026-08-19

Patch — the canonical-commit refusal now names a non-lossy way to carry the work it just stranded, listing the operator's actual staged paths. Adopt with `bin/adopt.sh` or `update.sh`.

### Changed
- **`vault-worktree.sh guard` tells you how to move your staged work into the worktree it is sending you to.** The refusal was true in every line and answered the wrong question: it said *where you should have worked*, never *how to move what you have already written*. `ensure` cuts a fresh branch off `origin/main` and carries no working state, and nothing said so.
  - **The state the refusal leaves behind is the hazard, not the refusal.** The guard is fail-closed and destroys nothing — but it can only decide *after* the work is staged, because it reads the staged set to permit the gitlink-only commit. The reflex rescue for "move an edit out of a checkout I should not be in" is `git diff > patch && git checkout -- .`, and `git diff` reports **unstaged** changes only: against a fully-staged tree it writes a 0-byte file and exits 0, so the save looks successful and the discard that follows removes the only copy. Discarded worktree changes were never git objects, so unlike a lost commit they cannot be recovered from the object store. Reproduced at v1.73.1, byte-for-byte: the patch file measured 0.
  - **The advice is path-scoped, and that is load-bearing rather than a detail.** `git stash push --include-untracked` was verified in a fixture to take a peer's untracked file and remove it from their tree — precisely the clobber this guard exists to refuse, reintroduced by its own remedy. The printed line scopes to the operator's paths (`git stash push -m carry -- <paths>`), which left the peer's file untouched in the same fixture. `refs/stash` lives in the common git directory, which linked worktrees share, so `git -C "$WORK" stash pop --index` reaches a worktree on a different branch and restores the staged/unstaged split.
  - **It prints the operator's real paths, not a placeholder.** The guard is the one component that knows the staged set at that instant — it has just read it to make its own decision — so the line is runnable rather than a template to fill in. Paths come from `--name-only --no-renames -z` (a rename needs the old name's deletion as much as the new name's addition) and are `%q`-quoted, so a path holding a space or a quote survives into a pasted command. Beyond 20 paths it says how many it did not list and how to see them, rather than truncating silently.
  - **Conditional on there actually being staged work.** `git commit <path>` reaches this guard with an empty index, and there the work is genuinely *not* staged — so `git diff` would capture it and the warning would be false. CI asserts that absence as a control, since advice printed unconditionally is boilerplate rather than a reading of the state the guard found.
  - **The reporter's shape was accepted rather than escalated.** The precedent they raised — `update-writes-canonical-against-the-worktree-convention`, where wording-only was declined because the wording named a route the engine's own gate then refused — was checked against and does not apply: every step of this carry is a stash and a pop, so nothing in it meets a gate. The stronger alternative, having the guard move the work itself, was declined for the reason they gave: a gate that silently relocates your files is worse to be surprised by than one that only tells you how.
  - **Pinned by a gate that asserts its own preconditions and rejects the near-miss.** The check runs the line the guard prints instead of matching its wording, then requires the peer's untracked file to survive and the work to arrive in a worktree — so a better-worded fix still passes. Both preconditions are asserted (something is staged; the guard exited 1), because a fixture that forgot to re-stage produces a refusal on an empty index and a uniform red that means "fixture broken", not "feature missing" — which is exactly how this test first failed. An unscoped `git stash push` reads as a fix and passes every other assertion; the pathspec separator is required explicitly, and that mutation was run and rejected. `Proposal: canonical-commit-refusal-strands-staged-work-and-names-no-way-to-carry-it`

## [1.73.1] — 2026-08-18

Patch — both pinned RAG embedder deps `doctor.sh` was reporting advance, one per commit; verified by install *and* embed across the whole supported Python range. Adopt with `bin/adopt.sh` or `update.sh`; `update.sh` re-syncs the vault's `.rag/venv` to the new pins automatically.

### Changed
- **`scaffold/rag-requirements.txt` bumps two pins**, one per commit so a bad bump stays bisectable: `huggingface_hub==1.28.0` (was `1.27.0`) and `onnxruntime==1.29.0` (was `1.28.0`). These are the two `doctor.sh` reported on every consumer session, and a consumer cannot fix either one locally — the file lives in the pinned submodule, so a local edit is refused by the next advance or carried forward silently while the pins stop matching the engine's. Handing them upstream was the only correct action available, and both reports did.
  - **Verified by install *and* use across the whole 3.12–3.14 range**, not on one interpreter: fresh venvs on 3.12.13, 3.13.14 and 3.14.6 each installed the full pinned set with `pip check` clean and embedded three known texts through `bge-base` at 768 dimensions, every component non-zero. Both reporters flagged 3.12 and 3.13 as *unverified here, not verified-clean* — that gap is closed rather than carried forward. `uv venv --python 3.12` fetches a standalone interpreter, so the floor costs nothing to cover and is where a compiled dep drops support first.
  - **`huggingface_hub` is pure Python** (`py3-none-any`, `requires_python >=3.10.0`), so the compiled-wheel-lag hazard governing this file's other pins does not apply; `fastembed==0.8.0` asks for `huggingface-hub<2.0,>=0.20`. Its vectors are **bit-identical** to the previous pinned set's on all three interpreters. `Proposal: bump-pinned-huggingface-hub-1-28-0`
  - **`onnxruntime` is the compiled pin and the one that moves the numbers.** `cp312`/`cp313`/`cp314` wheels all exist, so nobody in the supported range builds from source. Moving it alone perturbs the embeddings — **cosine 0.9999997, max component delta 1.5e-04** — while moving `huggingface_hub` alone leaves them bit-identical, so the drift attributes to this dep's kernels and to nothing else. Dimension is unchanged at 768 and no reindex is implied at that magnitude. `Proposal: bump-pinned-onnxruntime-1-29-0`
  - **The drift is identical on 3.12, 3.13 and 3.14** — a deterministic one-time version step, not per-machine floating-point noise. That is what makes it worth stating as a fact rather than a caveat: a consumer whose store was embedded under `1.28.0` and whose queries run under `1.29.0` is mixing two numerically-different embedders in one similarity space, harmlessly at this magnitude, and knowably.

### Docs
- **`rag-requirements.txt`'s header now names the invariant that actually moves.** It argued for a reproducible venv because "an embedder silently changing version is exactly what would corrupt a vector store without any error", then named dimension as the only property to check — so the next person bumping `onnxruntime` would verify the one thing this bump leaves alone. The header now says an `onnxruntime` bump can perturb embeddings *without* changing their dimension, with the measured magnitude, and says to check it. Taken from the reporting proposal's held-loosely offer, which was the more valuable half of that report.

## [1.73.0] — 2026-08-18

Minor — `lint-docs.sh` check 2 now reads `SCHEMA.md` and `README.md` as well as `USAGE.md`, and catches a reference written as a path. Adopt with `bin/adopt.sh` or `update.sh`.

### Changed
- **A stale doc pointer is caught wherever the docs write it, and however they write it.** Check 2 extracted candidates with a backtick-anchored bare-name pattern and resolved each under `bin/`, from `USAGE.md` alone. Two gaps followed, and the first is the one that stings: `/` and `.` are outside the character class, so a reference written *with its directory* produced no match at all — not `adopt.d/<step>.sh`, and not `bin/reflow.sh` either, a file the rule exists to check. **A reference escaped the gate by being more precise.** The second is plainer: `SCHEMA.md` documents the same `bin/` surface in more depth and `README.md` names tools too, and neither was ever opened.
  - **Found by reading, not by the gate** — the instance was a `USAGE.md` line crediting the banner to an adopt step deleted at v1.13.0. It survived 58 releases while this check reported "no stale command references" on every one of them. Measured at v1.72.0, by the rule's own convention: of 101 backticked script references across the three docs, 44 were unmatchable by the pattern and 58 more sat in files it never read.
  - **Fail-open and self-concealing, which is what made it worth a release.** The success line reads identically whether a reference was checked or never seen, so a stale pointer is indistinguishable from an audited one — and the docs are what a consumer reads to learn the engine.
  - **Bounded to the engine's own top-level directories** (`bin/`, `skills/`, `scaffold/`, `adopt.d/`, `.github/`), skipping any token carrying `$`, `~` or `*`. Docs legitimately name paths that do not exist in this repo — consumer-side (`~/.claude/spawn-session`), templated (`$WIKI/.wiki-gates.conf`), globbed — and a check that fails closed on correct prose gets weakened back out, which is worse than the gap it replaced. The allow-list is a closed set, so a **new** top-level directory falls outside it silently: that is this same gap one level up, and it is the part of the shape held with least confidence.
  - **The gate immediately rejected this release's own documentation**, which named the deleted adopt step inside backticks while explaining the fix. The sentence was reworded rather than the guard widened.
  - **A dependent CI fixture went red for the right reason and was completed, not exempted.** The worktree-skill step copies a partial tree; with check 2 now resolving path-shaped references from the root it is handed, the fixture had to carry `adopt.d/` too. Teaching the check to skip a missing directory would have re-created the original failure exactly — a deleted directory silencing every reference to it.
  - **Pinned by a step that asserts its own precondition and both directions**: the shipped docs are green before any probe, each of four probe shapes is caught *and* named, the gate returns to green after each probe is removed, and correct prose naming consumer-side, templated and globbed paths is left alone. Verified red against the previous check.

## [1.72.0] — 2026-08-18

Minor — session-lease liveness moves into `bin/lease-lib.sh`, so the session banner and `vault-worktree.sh peers` stop disagreeing about who is live. Adopt with `bin/adopt.sh` or `update.sh`.

### Added
- **`bin/lease-lib.sh`** — sourced, never executed: the one definition of lease liveness (`lease_live`, `lease_finished`, `for_other_live_leases`, `count_other_live_leases`) together with the registry's location and its two thresholds. `vault-worktree.sh` and `session-banner.sh` both source it.
  - **A library rather than a helper each caller re-derives.** `vault-worktree.sh:122` already said liveness is decided in ONE place so `peers`, `for_other_live_leases` and `gc` cannot disagree — but that guarantee only ever covered call sites inside that file, and the banner is in another one. Making the decision importable is what makes the comment true for a fourth surface, and for the fifth nobody has written yet.

### Fixed
- **The session banner no longer announces a provably-finished session as a live peer.** It inlined its own walk over the lease files applying the heartbeat test alone, so a lease whose worktree and branch were both gone — the proof `lease_finished()` reads — was counted at session start while `peers`, run against the same directory seconds later, reported none. Reproduced at v1.71.0 before the fix and pinned by a CI step that goes red against the old renderer.
  - **Fail-open, and the cost is not the wrong line.** Nothing refused and nothing was lost; a confident warning was simply wrong, with no way to tell a ghost from a real peer. What that spends is the *next*, genuine warning — the registry's own stated failure mode at `vault-worktree.sh:96`, "a registry that shows ghosts stops being read". It also self-clears at the stale cutoff, which is what makes it read as transient rather than as a divergence that recurs on every unreleased lease.
  - **The reporter's own caveat was the real design question, and it resolved in favour of sharing.** The peer block was written to a "local file reads only, no git" constraint, and `lease_finished()` runs `git branch --list` — so the obvious fix appeared to contradict the constraint it had to satisfy. It does not, because of the order of the tests: the structural proof reaches git **only** for a lease whose recorded worktree directory is already gone from disk. Every live session, and every crashed one, is still decided by file reads alone, so a vault with no ghosts pays no git at all and the session-start path is unchanged in the common case.
  - **The count, not just the test, is now shared.** The banner needed a number, and a caller that walks the lease directory itself to get one is how the divergence started; `count_other_live_leases()` walks with `for_other_live_leases`, so the banner and `peers` cannot select different leases either.

### Docs
- **`SCHEMA.md` and `USAGE.md` described a banner that stopped existing at v1.13.4** — both still showed the `· claude code <ver> ✓` segment that release removed, and `USAGE.md` credited `adopt.d/40-session-banner-hook.sh`, a step deleted at v1.13.0 when `session-boot.sh` took over the banner. Corrected alongside the change that touches the same renderer, together with the peer fragment neither file mentioned.

## [1.71.0] — 2026-08-17

Minor — accepting `checkpoint`'s mining offer now *starts* the pass, through a session adapter your machine supplies. Adopt with `bin/adopt.sh` or `update.sh`.

### Added
- **`bin/spawn-session.sh`** — a seam for starting a session elsewhere, on the same pattern as `session-checks.d/`: the engine knows a session **can** be started, an executable at `~/.claude/spawn-session` knows **how**, and the engine never learns which host it is driving. Contract is four lines — working directory and prompt in as `$1`/`$2`, a handle out on stdout line 1, exit 0 only once the session is running. Anything richer would put one host's semantics into a boundary-agnostic engine.
  - **The one failure that matters here is fail-open, not fail-closed.** A reported handoff that did not happen converts an *accepted* decision into a silently lost one — strictly worse than never offering to spawn, because the operator stops looking. So no adapter, a non-executable one, a non-zero exit, a hang, **and exit 0 with no handle** all land on the same printed-by-hand fallback, each naming which failure it was. The sharpest case is an adapter that prints a handle and *then* exits non-zero: it got far enough to name something it did not start, and that handle is discarded.
  - **A hang is bounded, because it is the worst of the three outcomes.** An adapter that runs the session in the foreground never returns, and a caller stalled with no status has nothing to attribute the stall to. Killed at `$WIKI_ENGINE_SPAWN_TIMEOUT` (default 20s) and degraded to the fallback, exactly as a failure is.
  - **Carries what the hard safety rule asks of a deliberate spawn**, rather than resting on the current call graph: `CLAUDE_SPAWN_DEPTH` is incremented for the child and refused above a small cap, and an identical `(cwd, prompt)` spawn inside a 90s window is refused — the realistic double-spawn is a caller re-running this after output it read as ambiguous. A non-numeric depth **refuses** rather than reading as zero; a guard that treats garbage as "not nested" is one that fails open.
  - **No adapter is shipped, deliberately.** It is host-specific and lives on the consumer machine, the same division as `session-checks.d/`. A machine without one is never worse off than before — it gets the printed steps, which is all it ever had.

### Changed
- **`checkpoint` §6: accepting the offer starts the pass instead of describing how to start it.** v1.70.0 moved the offer to the very end *precisely* so the parent would be free at that point — but it cannot deliver that while acceptance is only a suggestion. The parent had committed, integrated, retired its worktree and reindexed, and still could not close out: the accepted outcome lived entirely outside it, unstarted. So the operator either kept a finished session open as a reminder, or the accepted verdict quietly became a deferral — for reasons with nothing to do with whether mining was worth doing.
- **The invariant is now stated as "no *return* edge", which is what it always meant.** v1.70.0 recorded zero edges in either direction, and this adds a one-way start back. The ban was never on causing the other skill to run; it was on the two calling each other, the hook ban one layer in. `skill-candidates` invokes nothing, so the graph is a single arrow and not a loop — and the sentinel and bound above hold even if that skill later grows a caller. Starting something that can reach `checkpoint` is still banned, and so is firing this from a lifecycle event.

## [1.70.0] — 2026-08-17

Minor — `checkpoint` offers the skill-mining pass instead of running it. `skill-candidates` records its own verdicts. Adopt with `bin/adopt.sh` or `update.sh`.

### Changed
- **`checkpoint` §2b is gone; §6 offers the pass and stops.** The mining step ran `skill-candidates` automatically inside every checkpoint, "not as a suggestion at the end", and the operator had no way to decline. The argument for that was that the sweep is cheap in steady state — true, in *tokens*: it starts from the newest verdict note and reads only what changed. **But the cost that lands on the operator is not tokens.** It is a set of develop/discard/defer decisions injected at the moment they are trying to close out unrelated work, and a `develop` verdict opens a chain — author a skill, write an eval, fix the fixture — begun by a checkpoint they ran to record something else. Cheap to run and free to answer are different properties, and only the first was ever measured.
  - **The offer moved to the END, after commit and integrate, rather than staying where §2b sat.** Both constraints that pinned §2b in place are satisfied better there: mining still has this session's notes to read, because they are now committed rather than merely written; and §0's worktree is retired by then, so a run that accepts opens its own tree instead of writing into one the checkpoint still holds. That second reason did not exist while the two shared a pass, and it is what makes "later, separately" a real option rather than a phrase.
  - **Declining costs nothing and needs no new mechanism.** No backlog file, no flag, no environment variable — an opt-out nobody remembers exists is the same as no opt-out. The evidence is the committed notes; a later run re-derives every candidate from the same record.
- **`skill-candidates` now takes a worktree and writes its own verdicts** — `type: decision` notes tagged `skill-candidate`, one commit, `integrate`, `gc`. It previously wrote nothing and handed verdicts back to `checkpoint`, which ran it and owned the commit.
  - **This half was NOT proposed; it is what the proposed half required.** The report asked for the call to be removed while keeping "hands verdicts back rather than writing them itself". With the call gone there is no caller to hand them to, so a standalone run would end by printing decisions the operator had just made beside a note that they are unrecorded — the shape of a pass that did not happen.
  - **The report's own `defer` option depended on the write it removed.** It argued no new mechanism was needed because deferrals already compound as verdict notes carrying their count. They do — but `checkpoint` §2b wrote those notes, not `skill-candidates`. Removing the call removes the only writer.
  - **Silent, and self-perpetuating, which is why it was worth overriding a stated criterion.** The two-modes check keys on whether any `skill-candidate` verdict note exists. A vault whose verdicts are never written is indistinguishable from one never mined, so every later run reports backlog mode over the whole record and re-asks everything already settled — and a `defer` loses the count that was the entire reason to record it. The failure looks exactly like the ordinary first run.
  - **Recording is not invoking, so the cycle stays broken.** The rule was never "the callee must not write" — it was that the two must not call each other, the hook ban one layer in. Nothing here calls `checkpoint`, and `checkpoint` no longer calls this: **zero edges in either direction**, which is strictly stronger than the one-way edge it replaces, and is what let the write move to the skill that produces the verdicts.
  - **The worktree is taken up front, not at §7**, so a run cannot discover halfway through that it has verdicts and nowhere safe to put them.
  - **Becoming a writer put this skill under `lint-docs.sh` check 4 for the first time**, which immediately went red: its `description:` named `raw/sessions/` with no canonical tree beside it. The gate was right — a description is not a step and cannot name a tree — so the path came out of the description rather than the guard being widened to admit it.
- **No new gate for the acyclicity criterion**, deliberately. The report asked that the one-way edge be preserved, and it is, more strongly — but no such cycle has ever occurred here, and a mechanical check for it would have to key on two skills by name, against this file's own rule of asserting properties rather than participants. Left unbuilt rather than guessed at, the same call as the missing-CHANGELOG-section case in 1.69.0.

## [1.69.0] — 2026-08-14

Minor — a released `CHANGELOG` heading must have its tag, and nothing checked that before. Adopt with `bin/adopt.sh` or `update.sh`.

### Added
- **`bin/lint-changelog-tags.sh`** — a version with a `## [x.y.z]` section must have a `vx.y.z` tag. This closes the gap `1.44.1` fell through, and it fell through because **no instrument here pointed at it**: `lint-docs.sh` and `lint-proposals.sh` never read `CHANGELOG.md`, and `release.yml` runs only *because* a tag was pushed — so the one case it structurally cannot observe is the tag that was never cut. It took a verify pass on a consuming vault's engine page, three weeks late, to notice.
  - **The hard part is not detection, it is knowing when a missing tag is legitimate.** Writing the section always precedes pushing the tag, so the entry being released has none for as long as the release takes. A gate blind to that would redden the merge that RECORDS a release — the shape this repo has already shipped twice, as a stale generated ledger failing the arrival that staled it and as the soft-wrap gate rejecting the proposal files it exists to receive.
  - **So the rule is neither "every heading" nor "every heading but the top one":** a heading is due its tag once its entry was **already on `main` when the newest tag was cut**. Cutting any tag is the moment every entry already in the file had its chance.
  - **That test deliberately ignores both file placement and version order, because neither is reliable here.** `1.66.1` sits *above* `1.67.0` in the file, so "topmost" is not "newest"; and a tag cut retroactively is newest by date while oldest by line, which is why the comparison picks the newest tag by **version**. A gate keyed on either would have had a trap in it.
  - **Latency is inherent and stated rather than hidden:** a skipped tag is caught on the *next* release, not at the moment it is skipped. Until something else ships, "not tagged yet" and "never tagged" are the same observation, and one release cycle is the earliest any gate can honestly separate them.
  - **Proven against the real defect, not a synthetic one.** With `v1.44.1` temporarily removed, the gate names `1.44.1`, the commit that introduced its entry, and the remedy; restored, it goes green. The fixture pass then walks a whole release lifecycle — tagged release green, **entry merged with the tag not yet pushed still green**, green again after the tag, red once a later version ships past it. The in-flight assertion is the one that matters, and it is the one a break-it-once test would never have written.
  - **Refuses a shallow clone** rather than reporting a clean pass over a history it cannot walk — the "check that can never be red" class this repo has now shipped fixes for three times. It lives in the CI job that checks out with `fetch-depth: 0`, since the other job is shallow by default.
  - Not covered, and a different defect: a *tag* with no CHANGELOG section. Left unbuilt rather than guessed at, since it has never occurred here.

## [1.68.0] — 2026-08-14

Minor — the half of `engine-proposal` a reporter actually reads now carries the Expected-versus-fix check. Adopt with `bin/adopt.sh` or `update.sh`.

### Changed
- **A reporter is told to read their own `Expected:` against their own suggested fix, before sending it.** v1.67.0 gave *intake* that rule — the two can contradict each other, and the Expected wins. Both surfaces a REPORTER reads said something weaker: the guidance stopped at "separate what you OBSERVED from what you PROPOSE", and the block template asked for `Expected:` and `Suggested fix (HOLD LOOSELY)` as independent fields with nothing relating them. Intake is addressed to the other end of the handoff, so the reporter never reads it, and the check that catches the most common way an Expected goes wrong ran only *after* submission — one round trip late.
  - **The gap was asymmetric rather than absent, which is why reading the skill end-to-end never revealed it.** Every clause a reporter needs existed somewhere in the file; this one was in the half they are not the audience for.
  - **The specific error is repeatable: citing a precedent by its OBSERVABLE OUTPUT rather than by the behaviour that earns it.** A sibling tool's printed line is normally the only part of it a consumer ever sees — they run the tools, they do not read the internals — so "cite a precedent" and "quote what the precedent prints" feel identical from that chair, and only the second can specify something unreachable. The template now asks, under `Expected:`, what the cited tool *does* that lets it say this.
  - **The motivating case is this engine's own `lint-announce-resolved-vault`** (v1.66.0), whose recorded `reason:` already states it, so the evidence is verifiable here in one lookup rather than taken on the reporter's word. Its stated Expected was unreachable by its stated fix; intake declined the prescription and shipped the retarget that produces it, and the observation was confirmed in full.
  - **Not claimed: that this would have changed that outcome.** The reporter held the fix loosely as instructed and intake did its job. This buys one saved round trip per occurrence; it is a cheaper place to catch one class, not a gate that was missing.
  - The intake section is **unchanged** — the diff touches zero lines of it. Moving the four-claims table into a shared section was declined by the reporter and stays declined: it is written as maintainer-facing scepticism, and addressed to the person filing it reads as distrust, which discourages reports. A reporter needs one check, not the whole table.
  - No change to the block's parsed shape, so blocks already drafted stay valid — `engine-proposal.sh` parses only `slug:` and `boundary:`, never `Expected:`, `Observed:` or `Suggested fix`.
  - Reported from a consuming vault as `expected-vs-fix-check-is-intake-only-not-reporter-facing`; **accepted**, and built as proposed.

### Added
- **`lint-docs.sh` gains a seventh check: a defect-report template's Expected-versus-fix rule cannot be sited on one surface only.** The proposal asked for the rule to be mechanically checkable rather than restated in a form that can drift, and single-siting is the whole defect — so the gate asserts the template's own `Expected:` field points at the fix, and that the rule appears in at least **two** sections.
  - **It asserts the property, not the wording**, which is the failure mode a gate written from one implementation walks into. Proven in both directions before shipping: red when either site is removed, red when the rule survives only inside a fence (a template or quoted example instructs nobody), and **green when the rule is reworded but stays sited** — the near-miss a break-it-once test would have passed. Measured before any edit, the live file had the rule in exactly **one** section.
  - Keyed off any `SKILL.md` shipping a defect-report template rather than off one skill by name, so the next such template inherits the gate instead of re-arming the class.
- **A gate pinning the harness fan-out shape** (CI only; rode here under `[Unreleased]` per this file's own rule). `capture-scales-with-harness-fanout` was reported independently of `rag-capture-skip-headless-one-shots` and described the same phenomenon from the other end: not the block's emptiness but the buffer's *size becoming a function of fan-out*, with the downstream cost measured — `rag-build` indexes `raw/sessions`, so 144 content-free chunks, **9.4% of one vault's whole index**, came from a single day.
  - **It was already fixed when it was intaken**, by 51ef084 (v1.65.0), which shipped an hour earlier in the same drain. It is pinned rather than closed on paper, because "it does not reproduce" is a statement about today: at v1.64.0 thirty ephemeral directories add **+30** blocks, at v1.66.0 they add **0**, and a real repo files one block in both runs — the control that keeps an empty buffer from being mistaken for a fixed one.
  - **Deliberately a second gate, not an extra assertion in the first.** The existing one fans out over a workspace whose repositories exist but are unchanged; this one over directories containing no repository *at any depth*, outside the vault — what a harness running one headless one-shot per query actually creates. The two reach the suppression by different routes through the selection logic, and only one of them was covered.
  - **The report's open question is answered as *capture*, not *embedding*.** A block never written cannot become a chunk; suppressing only at embed time would leave the buffer full of filler for the human distillation pass, which is the cost the sibling report measured. Its suggested shape — skip when no repository exists at any depth *and* the directory is outside the vault — was not built as stated: keying on the block's own emptiness subsumes it, needs no vault-relative path test, and also covers an interactive session that did nothing.
  - Not addressed, and not an engine defect: content-free blocks already in a consumer's buffer and index stay until pruned and reindexed once, by hand.

## [1.66.1] — 2026-08-14

Patch — v1.65.0's own documentation overstated what it removed, in `SCHEMA.md` and in the script's comment. Adopt with `bin/adopt.sh` or `update.sh`.

### Fixed
- **The `unchanged since` line is not gone; it is only unreachable when it would be the whole block.** v1.65.0 suppressed the capture when a run observed nothing, and both its documents described that as removing the line outright. A **mixed** session — one repository with new state, another already recorded — still names the second on its `unchanged since` line, because there the attribution rides *alongside* content rather than *instead of* it. `SCHEMA.md` and the comment above the emitter now say so.
  - **Found by a verify pass on a consuming vault's repo page, not by any gate.** A stale comment fails nothing, and the prose that was wrong was written in the same release as the code it described — which is the case a verify pass exists for and the one an author is worst placed to catch.
  - **The behaviour is now pinned**, since nothing asserted it: a mixed session must still emit the line. Proven able to fail by breaking the emitter and watching only that assertion go red — the first mutation attempt hit the *wrong* one of two identical `if [ -n "$unchanged_lines" ]` lines and the gate stayed green, which would have recorded a false pass as evidence.

## [1.67.0] — 2026-08-14

Minor — `engine-proposal`'s intake pass now reads an arriving report as four separable claims instead of two. Adopt with `bin/adopt.sh` or `update.sh`.

### Changed
- **Intake enumerates what a report is made of: observation, mechanism, Expected, acceptance criteria.** It already warned that the *mechanism* may be wrong while the observation is real. The two halves it never named are the ones that have actually decided shapes here, and both read as neutral — which is why they slip past the scepticism the suggested fix receives.
  - **An acceptance criterion is a claim about the system, so falsify it.** One, flagged by its own reporter as the part most likely to be dropped, was false; building to it would have added a mechanism — and a change to an on-disk contract — to guarantee a property that already held. A property that already holds gets a **regression test, not machinery**, and the rejection goes in the record so the next reader does not re-derive the fear and read the absence as an oversight.
  - **The Expected clause can rule out the report's own suggested fix.** They can contradict each other, and the Expected wins: it is the behaviour wanted, while the fix is a guess at how to reach it. Shipped after exactly that — a report asked only for an announcement, but the sibling message it cited as its model is one only a tool that *retargets* can emit truthfully, so its stated Expected was unreachable by its stated fix and a fork that looked like a taste call had already settled itself.
  - Deviating from a specified shape still needs a technical reason rather than a cosmetic one; "your stated Expected is unreachable by your stated fix" is one, and it belongs in the outcome's `reason:` so it reaches the reporter.
  - Folded in from a consuming vault's `skill-candidates` pass, where the pattern cleared the bar at four dated occurrences over three weeks with a documented cost in each. Declined as a *new* skill on the operator's call — this description already claims the intake design-review pass, and a rival would have made both fire less reliably.

## [1.66.0] — 2026-08-13

Minor — the tools that issue a verdict about vault content now resolve the tree the operator is standing in, like the generators already did. Adopt with `bin/adopt.sh` or `update.sh`.

### Fixed
- **A verdict is now about the tree you are standing in.** `lint.sh` bound `$WIKI_PATH` directly, so a bare run from inside a session worktree printed `lint: all checks passed` — exit 0, **nothing on stderr** — about the *canonical* checkout, while the worktree it was run from went unexamined. Fail-open, and disguised: `pre-commit` lints the committed tree (`lint.sh --wiki "$ROOT"`), so the hook could fail on a violation the hand-run had just called clean, which reads as a broken hook rather than as two tools answering about two trees.
  - **The reported fix was declined, for a reason the report could not have had.** It asked for "the same unprompted stderr announcement `gen-projects-index.sh` already emits". That sibling does not merely announce — it **retargets**, and its line reads *targeting `<worktree>` — the working tree cwd is in, not `$WIKI_PATH`*. Only a tool that switched trees can say that truthfully, so the report's own Expected output is unreachable by announcement alone, and announcing "targeting canonical" would leave the two tools disagreeing exactly as before.
  - **This is not a new convention; it is the documented one, applied.** `wiki-root-lib.sh` already says only tools whose target is *tracked vault content* resolve this way. `lint.sh`'s seam reads already go through `resolve_seam_file`, with a comment noting that `pre-commit` lints the worktree. It was built to lint a worktree — only its root resolution was left behind.
  - **Blast radius measured rather than asserted.** Explicit `--wiki`, cwd in the canonical checkout, and cwd in an unrelated repository are byte-identical and silent, each proven by an assertion paired against its opposite. The retarget fires only in the reported case.
- **Four siblings had the same defect; one of them was a WRITE.** `lint-summary-volatility.sh` bound `$WIKI_PATH` while `--seed-baseline` writes a tracked baseline file — and the comment beside that write cited `resolve_wiki_root` as its protection *without the code ever calling it*. Run standalone from a worktree it seeded the **canonical** tree, dirtying the shared checkout that worktrees exist to protect. Demonstrated live: against the pre-fix code the new gate reports the seed landing in canonical. `lint-links.sh`, `lint-memory.sh` and `verify-status.sh` had the read-side gap. The umbrella lint hid all four, because it passes an explicit `--wiki` to its children.
  - The RAG family and the machine/engine-wiring family (including `upkeep`) are deliberately untouched, per the exclusion list in `wiki-root-lib.sh`: `.rag/` and `engine/` exist only in the canonical checkout, so retargeting them would invent a bug rather than fix one.
  - Reported from a consuming vault as `lint-announce-resolved-vault`; **partially accepted** — the observation confirmed, the prescription replaced, and the class swept.

## [1.65.0] — 2026-08-13

Minor — the SessionEnd capture stops filing blocks that carry nothing, so a harness fanning out headless one-shots no longer floods the raw buffer. Adopt with `bin/adopt.sh` or `update.sh`.

### Changed
- **A capture that observed nothing appends nothing.** One block per session is the right rate for interactive work and the wrong one the moment anything spawns headless one-shots — a benchmark, a trigger evaluator, any fan-out running one query per process. A one-shot touches no repository, so the block it files is *structurally* empty. Measured on a consuming vault: **79 blocks in a 21-minute window, 65 of them content-free**, crowding out the 14 that carried a keeper and turning the distillation pass into manual separation. The buffer is designed as a small scratch space a periodic drain empties cheaply; at that ratio it stops being either.
  - **Keyed on the block's own emptiness, not on the session.** The alternative axis — ask whether the session was a non-interactive one-shot — depends on the harness exposing that in the hook environment, which it may not. Emptiness needs nothing from the host, and additionally suppresses an interactive session that genuinely did nothing.
  - **Not silent, because "nothing was captured" and "the hook is broken" must not look alike.** A suppressed run prints its reason — no repo activity in the window, or every repo already recorded — and exits 0. The session is still evidenced, on stdout where the operator is, rather than in a buffer written for a later reader who did not want it.
  - **`--note` and the transcript pointer still count as content**, so a session worth keeping can force a block. Suppression would otherwise have swallowed the escape hatch the tool already had for read-only work it cannot see.
  - **The buffer file is now created lazily**, immediately before the first append. It was created up front, so a fully-suppressed run in a fresh month left behind a file whose entire content was the promise of content.
- **One CI assertion is deliberately inverted.** It required the `unchanged since` line that a repeat session used to leave, so "a session happened here" stayed true at one line rather than a duplicated block. That was the right trade against **duplication** (v1.43.0) and the wrong one against **fan-out**: one empty line per one-shot. The test now asserts the opposite and carries the trade in a comment next to it, rather than being quietly deleted — and the assertions around it that protect the original duplication defect are untouched.
  - Reported from a consuming vault as `rag-capture-skip-headless-one-shots`; accepted, built on the second of the two axes the report offered.

## [1.64.1] — 2026-08-13

Patch — `prove-the-test-can-fail` advertised a scope wider than its method covers, so a neighbouring case had nowhere to go. Adopt with `bin/adopt.sh` or `update.sh`.

### Fixed
- **The skill now cedes the case it does not own: a verdict that already came back.** It answers a capability question — *can this check go red at all?* — by manufacturing a red against a check that has never failed. A different question shares nearly all of its surface prose: a diagnostic RAN, returned a result, and what that result measured is in doubt. That one is answered by controlling the measurement that already happened, which is the opposite method. Both are provoked by "it says it passed, but", and the description's own claim to prove "a PASSING check is capable of failing" read as covering either. The description now names the axis outright — **does a verdict already exist?** — and the NOT-for clause covers both polarities rather than only a check that is already failing.
  - **The clause describes the case, not a neighbour.** The engine ships no verdict-auditing skill and cannot assume a consumer installs one, so naming it would be a dangling pointer in the routing surface. Progressive disclosure means the router sees descriptions only, so a collision is decided before either body is read — which is why this is a frontmatter fix and the body is untouched.
  - **The same rule was already broken in the sentence being extended.** It named `scrutinize` flatly, which the engine does not ship either. It is now hedged in the form `update` already uses for the same problem — *any artifact-review skill (e.g. a `scrutinize` skill)* — keeping the retrieval token for vaults that have it without asserting it is installed.
  - **No gate was added for that class, on purpose.** The property that separates a correct reference from a dangling one is whether it is hedged as an example or asserted as installed, and a token-matching gate cannot see the difference: run against the fixed file it still flags all three cross-references, including the two that are correct. A gate loosened until it stops flagging those is a gate that can no longer fail — the trap `lint-docs` check 3 documents against itself.
  - Reported from a consuming vault as `prove-the-test-can-fail-cede-verdict-audit`; accepted as proposed.

## [1.64.0] — 2026-08-13

Minor — `checkpoint` now mines its own notes for skill candidates, and `skill-candidates` stops deciding on the operator's behalf. Adopt with `bin/adopt.sh` or `update.sh`.

### Changed
- **`skill-candidates` recommends; it no longer decides.** Its report carried a `Verdict` field the *skill* filled in, so an operator learned what it had chosen by reading the vault afterwards — and on its first real run it settled four of six candidates unilaterally, surfacing only the two it had already decided to build. Every candidate clearing the bar now goes to the operator as an interactive **develop / discard / defer** choice, including the obvious ones. A detection skill that also decides has quietly become an authoring skill with a filter.
  - **The change is not merely procedural: the skill's axes cannot see the question that matters most.** Recurrence and cost measure whether the *evidence* is real. Neither can tell whether a **skill is the right form** — notes that already load on demand may cover the ground with nothing needing to fire, and an always-on preference belongs in the vault's `CLAUDE.md`. That is exactly how the first run's top-ranked candidate was decided: it was declined on review for a reason the ranking had no way to represent. So a discard now captures the **operator's** reason, not the one the skill would have guessed.
  - **Batches rather than truncates.** Interactive question facilities cap questions per call, commonly at four, so six candidates is two rounds. Silently dropping the tail would report a filtered list as the whole list — the precise failure this skill exists to prevent.
- **`checkpoint` runs `skill-candidates` itself, as a new §2b.** Previously it only *told the reader* to run it afterwards, which meant it usually did not happen. Placed after §2 because the mining has nothing to read until the session's own notes have landed, and before §4 so the verdicts are linted and committed in the same pass instead of left loose. Cheap enough to run every time: in steady state the sweep starts from the newest existing verdict note rather than the whole vault, and only a never-mined vault pays for the backlog drain, once.

### Fixed
- **A cycle the auto-run would otherwise have created.** `skill-candidates` §7 said to record verdicts *through* `checkpoint`; with `checkpoint` now invoking `skill-candidates`, a callee that saved its results by calling its caller back would loop. The edge is now explicitly one-way — **the caller writes, never the callee**. `skill-candidates` writes nothing and invokes nothing: run from `checkpoint` it hands the verdicts back for that pass's open worktree to commit, and run standalone it prints them and states plainly that they are unrecorded until `checkpoint` runs. Structurally the same rule as the hook ban, one layer in.

## [1.63.0] — 2026-08-13

Minor — a new skill, `prove-the-test-can-fail`, which runs a new check against a broken subject instead of trusting that it works. Adopt with `bin/adopt.sh` or `update.sh`.

### Added
- **`prove-the-test-can-fail` — a check nobody has seen fail is a hypothesis.** A quiet check and a satisfied check are indistinguishable; the only evidence separating them is watching it reject something. The skill breaks the thing the check watches, runs it, requires a real red, restores, requires green, and then feeds it a near-miss it must also reject.
  - **Written because the rule was already written and did not transfer.** `lesson-a-constant-check-is-not-a-check` dates from 2026-07-27 and has been amended twice, and the same defect still shipped four more times in three weeks: v1.57.0's coverage check satisfied by the word *drainable*, v1.58.0's gate that could not go red because a stray backtick made it read a snippet as prose, the v1.62.0 fixture that passed trivially because the step it tested had silently done nothing, and v1.62.1's mode query that read a mention as a verdict. A rule you must remember is weaker than a procedure you run.
  - **Break the SUBJECT, never the assertion.** Deleting an assertion and watching the complaint stop proves only that you deleted it. The question is whether the check notices a real violation, which can only be answered by producing one — and the skill refuses to tune the mutation until the check goes red, since that fits the check to the test rather than to its subject.
  - **A red must clear three bars, each of which has failed alone here**: a non-zero exit (a step that never ran reports nothing, which reads exactly like a pass), a message naming the subject that was broken (a red for the wrong reason is not evidence), and proof the mutation took effect (the v1.62.0 sequence test passed because the step it depended on had quietly done nothing). Then restore and require green, because a check that is red on a mutation *and* red after restore is stuck rather than working.
  - **The near-miss step is the one the obvious procedure omits.** A check can go red correctly on a blatant break and still pass on a coincidence, and steps that only ever feed it genuine violations can never reveal that. Four concrete shapes are named from real defects: a longer word containing a grepped name (*drainable*), a same-prefix tag (`skill-candidates-meta` satisfying a query for `skill-candidate`), a member that inflates a count without belonging (`ci` matching inside "decision" — 112 of 117 notes against 9 real), and a version that never changes.
  - **Refuses outright on a dirty working tree**, which is a precondition rather than a preference: restore is `git checkout -- <path>`, so with uncommitted work in the way, restoring correctly and clobbering silently are the same command. It restores by explicit path, never `git add -A` or `git checkout .`, confirms the tree is clean afterwards, and stops loudly if restore fails rather than proceeding with an unrestored mutation. Outside a git repository it copies to scratch first and says which mechanism it is using.
  - **Reports both exit statuses and the red message as evidence**, on the ground that the verdict is an inference from them and worth less than they are. "It passed" is not a report, and a green with no red before it is recorded as *unproven* rather than as passing.
  - Proposed by `skill-candidates` on its first run and accepted on review; the evidence and the decision are recorded in the consuming vault rather than here.

## [1.62.1] — 2026-08-13

Patch — `skill-candidates` asked its two most important questions of the file text instead of the frontmatter, and both failed toward a confident wrong answer. Found on the skill's own first real run.

### Fixed
- **The first-run detector counted a *mention* of the skill as a verdict, so it declared steady state on a vault that had never been mined.** Mode was decided by `grep -l 'skill-candidate' memory/*.md` — but every note *about* this skill contains its name, including the two written the day it shipped. The run therefore expected none-or-one candidate where the honest answer was a backlog, which is exactly the under-reporting v1.60.0 added the backlog mode to prevent, re-entering through the query rather than through the rule. Mode now tests `^type: decision` **and** a delimited `skill-candidate` in `^tags:`; both halves are load-bearing, the first rejecting a lesson that discusses the skill and the second a near-miss tag that merely starts with the same letters.
  - **Driven red before green on a three-note fixture**: a mention-only lesson, a real verdict note, and a decoy tagged `skill-candidates-meta`. The old query returns all three, the new one returns only the verdict. Verified afterwards against a real 117-note vault, where the corrected query returns 0 — a genuine first run, which the old query had reported as steady state.
- **The cluster query had the same defect and inflated every count**, silently. `grep -l '<tag>' memory/*.md` matches the tag anywhere in the file, including inside ordinary words: on that same vault `ci` matched **112 of 117 notes** — it is inside "de**ci**sion" and "spe**ci**fic" — against 9 real ones, and `verification` matched 13 against 12. A twelvefold inflation makes the date spans it feeds meaningless, and nothing in the output looks wrong. Now anchored on the tags line with the tag delimited.
  - Fixed as the **class**, not the instance: a new rule states the general form — query the frontmatter, never the prose, since every note about a subject contains its name and short tags additionally match inside words.
  - **This is the vault's own `a-constant-check-is-not-a-check`, third shape** — the unanchored grep that let *drainable* satisfy documentation coverage for `drain` in v1.57.0. Reproduced verbatim in a skill written days later, which is the argument for the check being a habit rather than a memory.

## [1.62.0] — 2026-08-13

Minor — adopting a release that adds a skill no longer hands the vault a remedy that cannot work. `update.sh` reconciles a generated region it was already invalidating, and prints the order that lands it. **No gate changes**, and none needed to.

### Fixed
- **A release that ADDS A SKILL staled `index.md`'s generated catalog and reconciled it nowhere, so the one-line remedy `update.sh` printed was refused both ways.** The catalog is generated from the *pinned* engine's skills and `adopt.sh` links the new one, but no code path in the adoption route regenerated what it had just invalidated. `Proposal: adoption-leaves-the-skills-catalog-stale-so-the-pin-commit-is-refused-both-ways`

  | staged set | concurrency guard | lint | result |
  |---|---|---|---|
  | `engine` | allows (pointer-only) | FAILS (catalog stale) | refused |
  | `engine` + `index.md` | REFUSES (canonical) | not reached | refused |

  - **Fail-closed, so nothing was lost — filed for what it trains.** Both refusals printed their reasons and exited non-zero; the cost was a detour. But the only remedies left in canonical were `WIKI_WORKTREE=0` and `--no-verify`, and the v1.52.0 carve-out exists precisely to stop a gate teaching its user to bypass it.
  - **The bind is the SINGLE COMMIT, not either gate — so neither gate changed.** Split the change and each is satisfied on its own terms: the tracked content lands on a branch, the catalog check then passes, and what is left in canonical is a genuinely pointer-only staged set, which is the case the carve-out was built for. An earlier draft of this fix relaxed lint for a pointer-only staged set on the theory that the gate was circular. It is not circular — a legal order exists — so that draft was dropped rather than shipped. What was actually missing is the **order**, which an operator otherwise has to derive from the two-tree rule mid-adoption.
  - **`update.sh` now prints that order**, pointer commit **last** rather than first: take a worktree, regenerate, commit it there, integrate, then commit the pin in canonical. Running `update.sh` from inside a worktree does the first two steps for you and leaves only the commit — the same treatment the engine's repo page already gets, and for the same reason: `index.md` is ordinary tracked content, so it is written in the caller's own tree, or not written at all.
  - **CI walks the whole sequence** against a vault with the gate armed and two real tags differing by one added skill — real tags because `update.sh` advances tag-to-tag and re-execs the new tag's own copy of itself, so a fixture without them would exercise a different program. It asserts its own preconditions first, including that the pointer commit is still **refused** before the sequence runs, and ends by requiring the vault to lint clean.

- **`integrate` refused a session worktree whose vault sits under a symlinked path.** git answers with the PHYSICAL path (`--show-toplevel` and `--git-common-dir` resolve symlinks) while the shell's `pwd` keeps the LOGICAL one, so the identity test compared two spellings of the same directory and concluded they were different repositories. It then printed *"integrate must run from inside a session worktree"* at a caller who was standing in exactly that — fail-closed, with a message that sends the reader looking in the wrong place, since the only thing wrong is a path spelling. `/tmp` and `$TMPDIR` on macOS are both symlinked, so this reached any vault created under them. Both sides now resolve with `pwd -P`.
  - **Found by the sequence test above, and only after a control was added.** An earlier run of that test appeared to pass *without* this fix — because `update.sh` had silently failed to advance the pin in that fixture, so `integrate` had nothing to merge and succeeded trivially. The fixture now builds its own origin repository with a real `main` and two tags, because the workspace checkout a PR build provides is a detached merge ref with no `main` for `git fetch origin main` to resolve.

## [1.61.0] — 2026-08-13

Minor — the last level of the split chain stops cutting mid-sentence. `CHUNKER_VERSION` bumps to 4, so every vault re-chunks its pages once on the next `rag-build`.

### Fixed
- **A single-line item over the embedder cap reached the hard slice with no boundary left to try, and cut at a character count.** Filed as an improvement, not a defect: the behaviour was documented and intended. v1.55.0 said only the last level can break mid-line, v1.56.0 said an over-cap item falls back to LINE packing first, and both are true — but for one common page shape the chain bottoms out, because LINE packing cannot reduce an item that is a *single* line. A vault whose append-only log writes each entry as one physical line gives the chunker exactly one line per item, so `## `, `### `, the item boundary and line packing all pass it through unchanged to a cut at `MAX_CHARS`. `Proposal: hard-slice-an-over-cap-item-at-a-sentence-boundary-not-a-character-count`
  - **The slice now looks back from the cap for a sentence end** — a terminator, any closing quote or bracket, then whitespace — within a window that is a *fraction* of the budget (`SLICE_BACKOFF`, a tenth) rather than a second number to keep in step with the cap. With no boundary in that window it cuts at the cap, byte-for-byte as before; no word-boundary fallback was added, because the reporter's own acceptance criteria ask for exactly that unchanged path.
  - **Measured on the reported page shape** — 265 one-line entries, two of them just over the cap: chunks at the cap 2 → 0, chunk count unchanged at 268, and both cuts moved back onto a completed sentence. On a real vault log with no over-cap item the output is **byte-identical**, which is the other half of the acceptance criteria and was checked rather than assumed.
  - **The remainder is still emitted.** Dropping it would be the silent truncation v1.55.0 exists to have removed, and merging it into the following chunk would rejoin one item's tail to the whole of the next — the "several unrelated entries in one vector" problem v1.56.0 measured and fixed. Both alternatives were considered by the reporter and rejected for those reasons.
  - **Ranked low, and shipped anyway.** 2 items in 265 is 0.8%, and `rag-build.sh` already announces every occurrence, so nothing here was silent. It ships because the fix is small, the chain is otherwise complete, and the failure recurs by construction — log entries only get longer.

## [1.60.0] — 2026-08-13

Minor — `skill-candidates` gains the mode it was missing: a first run is a backlog drain and is supposed to return many. Adopt with `bin/adopt.sh` or `update.sh`.

### Changed
- **`skill-candidates` distinguishes a backlog drain from a steady-state pass.** As shipped in v1.59.0 the skill was written entirely in steady-state framing, and three of its own sentences would have suppressed the backlog it exists to find: *"`not yet` … usually the honest one"*, *"the record not yet showing a repeat is the ordinary case"*, and — the load-bearing one — *"a run that proposes six skills has stopped filtering"*. A vault that checkpointed for months without ever mining those notes has accumulated every procedure it repeated in that time, so on its first run six candidates is the **correct** result. The skill would have talked itself out of the work, which is the same under-reporting failure it was built to prevent, arriving from the other direction.
  - **The mode signal is free and needs no new state**: if no `skill-candidate` verdict note exists, the vault has never been mined, so this is a first run. Backlog mode sweeps the whole record; steady state sweeps forward from the newest verdict and re-checks anything previously marked *not yet*.
  - **The bar does not move between modes** — the same three tests either way. Only the expected count changes, which is what makes an unusual result legible: an empty **first** run means the queries are wrong rather than the record being clean, and a busy steady-state run means either a long un-mined stretch or a bar being applied loosely.
  - **Reporting and recommending are now separate.** Report every candidate clearing the bar, since trimming a real backlog to look disciplined discards evidence the record earned; recommend a small set to *build* first, because skills are written one at a time and eight authored in one sitting are eight thin ones. The rest keep their evidence and wait — nothing is lost, as the next run re-derives them from the same notes. The old rule now filters on the bar, never on the count.
  - Convergence is stated as the intended shape: the backlog drains once, and regular `checkpoint` runs keep every later pass near zero. **A steady state of nothing-to-report is the skill succeeding**, not a wasted run.

## [1.59.0] — 2026-08-13

Minor — a new skill, `skill-candidates`, which reads the curated record back out to find the procedures a vault has already proved it repeats. Adopt with `bin/adopt.sh` or `update.sh`.

### Added
- **`skill-candidates` — mine the vault's own durable record for skills worth writing.** A skill is worth writing when a procedure *repeats*, and the end of a long session is the worst possible moment to judge that: the session just finished always feels like the most significant one there has been, and from inside a single session novelty and recurrence are indistinguishable. The evidence already exists — `checkpoint` dates every session into `memory/` notes and a `log.md` line — so this skill reads it back out and reports ranked **candidates with the dated evidence behind each**. It is the inverse direction of `checkpoint`, which is why it runs *after* it and not instead of it.
  - **The bar is three or more dated occurrences, spread over time, with stable steps and a varying subject.** Two is a coincidence. Three inside one day is one piece of work with three parts. And if the steps changed every time, what recurred was the *problem*, so the answer is a lesson note rather than a skill.
  - **Read-only, so it takes no worktree** — the one skill here that needs no isolation, because it writes nothing for a concurrent session to clobber and has nothing to integrate. It says so explicitly, since every neighbouring skill opens with the worktree step.
  - **It never writes a `SKILL.md`.** Detection and authoring are different jobs; keeping this one to detection is what keeps it cheap enough to run every session. Each candidate gets a verdict — build · fold into an existing skill · `CLAUDE.md` instead · **not yet**, carrying the count so far — and an overlap check against every installed skill, read from the link directory so it covers skills from any source repo.
  - **Verdicts return through `checkpoint`** as a `type: decision` note tagged `skill-candidate`, and the skill reads those first. Without that, a declined candidate is rediscovered every run while the reason it was declined is lost — and a previous *not yet* is reconsidered only once its evidence count passes the count it was declined at.
  - **Counting `updated:` instead of `created:` was a fail-open reading, found by dogfooding the draft.** They answer different questions: `created:` is when the thing happened, `updated:` is when the note was last touched. Amending a note is the normal way a rule gets refined — 28 of 115 notes on the vault it was tested against carry one — so `updated:` migrates toward the present and every tag cluster piles onto the last few days. The spread-over-time test then passes for *every* subject, manufacturing the evidence rather than finding it. The gap between the two dates is now read in the other direction instead: a note written weeks ago and amended recently is a rule that came back, a real second occurrence recorded inside one file where a per-note count cannot see it.

### Changed
- **`checkpoint` §2 now names what the notes it writes are later used for.** The step gains one bullet: date the notes and keep them specific about what was *done*, because a note recording only a conclusion cannot afterwards be counted as an occurrence. It also states the order — `skill-candidates` runs after, never instead of, since it judges recurrence across weeks and has nothing to read until the session's own notes land — and names the verdict route back.

## [1.58.0] — 2026-08-13

Minor — `ensure-hook.sh` gains a knob it could not express, and the hook the engine documents finally states the budget it needs. Adopt with `bin/adopt.sh` or `update.sh`. **Anything already wired from the old snippet keeps the old behaviour** — add-only never edits a hook you have — so see **Migration**.

### Fixed
- **The documented SessionEnd wiring for `rag-capture.sh` carried no `timeout`, so the host cancelled it and every capture from a workspace root was lost.** A hook that names no timeout inherits the *host's* window, which the engine neither chooses nor hears about — and at SessionEnd that window is about a second, while the capture takes seconds as soon as the session's directory holds many sibling repos, because `touched()` runs git in each one. The script appends in a single block at the very END of its run, so a cancellation discarded the whole capture rather than truncating it. `Proposal: rag-capture-sessionend-hook-needs-explicit-timeout`
  - **Fail-open, and invisible from every surface the engine owns.** The wiring still reported itself wired, the script reported nothing because it never reached its own output line, and an empty buffer is indistinguishable from a quiet month — the same ambiguity `rag-capture.sh`'s boundary refusal is written to avoid, arriving through a different door. The one signal was a host message at process exit, which is the moment nobody is reading. A session in a *single* repo took the fast path and captured normally, so the buffer kept gaining entries and only the workspace-root ones went missing. Reported from a consumer vault: ~70 child repos, 3.14s direct, cancelled as a hook; the grace window bracketed at `sleep 1.0` completing and `sleep 1.5` cancelled.
  - **The snippet is the artifact, so the snippet is what was wrong.** `USAGE.md` and `SCHEMA.md` now carry `"timeout": 30` and say why the number is there — the cost scales with sibling-repo count, so the vault that most needs the timeout is the one whose session sits at a workspace root.

### Added
- **`ensure-hook.sh --timeout N`** writes `"timeout": N` beside `type`/`command`, so a slow deterministic hook can state its own budget instead of inheriting the host's. Without the flag the output is byte-identical to before — no key appears — so no existing caller changes. A value that is not a positive whole number is refused *before* any write: `"timeout": "30"` or `0` is worse than none, because the field is present and so reads as handled.
  - **An existing hook wired without a big enough timeout is REPORTED, never edited.** Add-only is the tool's contract, and editing the user's entry to insert a field is the one thing it promises not to do — but silence there would leave every vault that adopted the old snippet with a hook the host keeps cancelling and no signal anywhere. So it names the entry and the value to add, and exits 0. A *larger* existing timeout is the operator having already solved it, and is passed over silently rather than made into noise on the vaults that got it right.

- **`lint-docs.sh` check 6: a documented hook snippet must state a `timeout`.** Copy-paste is how a snippet becomes a machine's real wiring, so a snippet missing the field ships the defect to every reader. Scoped to the live docs — `CHANGELOG.md` is history and is never rewritten to suit a later rule, and `proposals/` quote a reporter's observed settings as evidence rather than as a recommendation.
  - **Its first version could not go red, and CI now proves it can.** The fence detector toggled on *any* line containing a triple backtick, and `USAGE.md` quotes one mid-sentence inside a table cell — an odd fence count, so the real hook snippet was read as prose and a doc with no timeout at all passed. A fence must now start its line, and a CI step removes the timeout from `USAGE.md`, asserts the fixture actually took, and requires the gate to fail on it.

### Migration
None required, and nothing breaks if you skip it — but a vault that wired auto-capture from the pre-1.58.0 snippet is still losing workspace-root captures. Add `"timeout": 30` to that hook entry in `~/.claude/settings.json`, beside its `"command"`. Adoption cannot do it for you: `ensure-hook.sh` is add-only and will report the gap rather than edit an entry you own.

## [1.57.0] — 2026-08-12

Minor — a new skill, `drain`, and a fix to the gate that was supposed to notice it.

### Added
- **`drain` — the engine-dev outer loop.** Handling engine work one report at a time, with a check-in between each, turns a day of work into a day of questions. This skill holds the whole work-list — open proposals, awaiting-merge *and* long-open pull requests, red CI, the gates, plus the consuming vault's pin, `verify-status` and `upkeep` queues — and runs each item to *released and adopted*: reproduce at HEAD, judge the reporter's prescription against the mechanism rather than its confidence, fix the **class** rather than the instance, drive the test red before green, fold the cycle's own drift into the same pass, then merge, tag, release, adopt, re-verify.
  - **It decides what most loops stop to ask**: release level by this repo's own SemVer rules, which shape to build *including declining a reporter's suggestion with the technical reason recorded*, the outcome and its reason, and provably-reversible cleanup.
  - **It stops for four things only**: a breaking change, destroying work with no other copy, a taste call the code cannot settle, and a gate that would have to be weakened to let the change land.
  - **It carries the loop's own failure modes**, each earned: measure before changing state, run a control before believing a fixture, age a fixture whose subject is time, never `git add -A`, do not move a correctness stamp further than you read, and establish a finding — reproduce it, check the timeline, read the closing comment — before filing it.

### Fixed
- **`lint-docs.sh`'s skill-coverage check passed on an incidental word.** It ran an unanchored `grep -q "$name"` over `USAGE.md`, so a skill whose name is an ordinary word was "documented" by any coincidental mention — `drain` matched *drainable* in an unrelated table row, and the gate reported full coverage for a skill nobody had written up. Found by adding that skill, which is the only reason it surfaced at all. It now matches the **backticked name**, the form every documented skill already uses, and CI pins both directions with a probe skill: an incidental mention must fail, the documented form must pass.

## [1.56.0] — 2026-08-12

Minor — a flat list page chunks on item boundaries instead of purely on size, so an append-only log is retrievable per entry rather than per 5k block. `CHUNKER_VERSION` bumps to 3, so existing vaults re-embed the affected pages once on the next `rag-build`.

### Fixed
- **A heading-less list page was chunked purely by size, so one embedding had to represent several unrelated entries.** v1.55.0 made such pages *indexable*; this makes them *findable*. The splitter preferred `## ` then `### ` and fell back to size packing, and an append-only log has neither — so entries that are individually self-contained were packed three to a chunk and the lead entry dominated the vector. `Proposal: chunk-a-flat-list-on-item-boundaries-not-on-size`
  - **Not a coverage failure — a ranking one.** Every character was embedded. Measured on one vault's log: 187 entries, median 1,475 characters, packed into 64 chunks at a median 5,115 — ~2.9 unrelated entries each. A query sharing the entry's vocabulary returned it first; a paraphrase of the same question did not return the page at all, with the containing chunk confirmed present in the index.
  - **The item is the retrieval unit.** A new split level sits between `### ` and size packing: when a block has no sub-headings and is a flat list, it splits on top-level item boundaries and packs consecutive items only up to `LIST_PACK` (2,000), well below the embedder cap — so a page of many tiny bullets does not become one chunk each, while an ordinary long entry stands alone. After: **155 chunks, median 1,766, ~1.2 entries each.**
  - **A continuation stays with its item** — indented text, a nested bullet, and a fenced block that itself contains bullet-looking lines, which is why the scan tracks fences rather than splitting on every matching line.
  - **An over-cap item falls back to LINE packing before it is ever sliced.** Caught by measurement, not by review: the first version pushed one page's largest chunk from 4,021 to 6,000 characters, because a list run is never split by the packer and arrived at the hard-slice path that had only ever seen a single over-long line. The list level had made a chunk *worse*.
  - **Structured pages are untouched**, asserted against a prose fixture chunked with the level disabled. Across the vault, only pages whose long sections are themselves bullet lists changed, and every non-whitespace character survives — verified by comparing the old and new output with whitespace removed.

## [1.55.0] — 2026-08-12

Minor — the RAG layer indexes whole pages instead of a truncated prefix, and gains a chunker module with a version stamp that invalidates vectors produced by an older split. Existing vaults re-embed once on the next `rag-build`; nothing else to do.

### Fixed
- **A page without `##` headings is now indexed whole instead of only its first 6,000 characters.** `rag-build.sh` chunked on `## ` alone and `rag_embed.embed()` truncated each chunk to a hardcoded 6000 — two reasonable behaviours composing into silent data loss. A page carrying no `##` became **one** chunk: in the reporting vault, `log.md` (one `# Log`, 233k characters of dated bullets) was **~2.5% embedded**, so the entire vault history was unreachable by recall. The failure was invisible exactly where it would have been caught — the record stored the *whole file's* sha, so the reuse check reported it current and every rebuild re-embedded the same stale prefix. Recall claimed coverage it did not have.
  - The split is now recursive and bounded by the embedder's own cap: `## ` section → `### ` subsection → whole-line size packing → hard slice. Only the last can break mid-line, and only for a single line longer than the entire budget; every emitted chunk carries the real line it starts on.
  - **The cap has one definition.** `rag_embed.MAX_CHARS` is exported and imported by the chunker, so the splitter is bounded by the same number the embedder enforces. The truncation in `embed()` stays as a backstop but can no longer be the thing that decides what gets indexed.
  - **Extracted to `bin/rag_chunk.py`.** The split lived inline in `rag-build.sh`'s python heredoc, where no test could reach it — which is why a defect this size survived. CI now exercises it with plain `python3`: no model, no venv, no network.
  - Records carry `chars` (what was actually embedded) and `cv` (`CHUNKER_VERSION`), making "is this chunk complete?" greppable rather than unobservable.
  - **The indexer now skips the CLASS, not a list**: `engine` plus anything dot-prefixed. This branch found the `.worktrees/` exposure independently of the v1.54.3 report and answered it more durably — an enumerated list is what missed it, and the class rule cannot miss the next one. `lint-docs.sh`'s fifth check was rewritten to assert that rule rather than list-equality with the shell walkers' `VAULT_SCAN_SKIP_DIRS`, since asserting the old list would fail a correct implementation, which is its own kind of broken gate. The shell walkers keep the explicit list, because `find` has no dot-directory default to build on.
  - Pages that *do* use `##` keep their exact previous shape — one chunk per section, preamble titled from the page — asserted in CI, since re-chunking every page in every vault is the easy accident here.
- **`rag-build.sh` no longer indexes session worktrees.** The skip set enumerated names (`.git`, `engine`, `.obsidian`, `.rag`) and so missed `.worktrees/`, which holds a full checkout of every page — that being the entire point of per-session write isolation. A build run while any session worktree existed indexed the vault **twice** and left half the index pointing into a directory that `vault-worktree.sh gc` later deletes: dangling pointers that resolve fine until they don't. Now skips the class — `engine`, plus any dot-directory — rather than a list that a new untracked directory can outgrow.
- **A chunker change is no longer inert on existing vaults.** The reuse predicate compared file sha and model, neither of which moves when the *split* changes, so a pre-fix index would have been kept until each file happened to change for some unrelated reason — the fix shipping as a claim rather than a behaviour. `CHUNKER_VERSION` now participates in reuse; an index without it is re-chunked on the next build, with no `--force` needed. CI strips `cv` from a built index and requires the rebuild to re-embed.

### Changed
- **The engine's `CLAUDE.md` router no longer tells every session that there are no embeddings.** Under *Working style* it still read "No embeddings — retrieval is the link graph + frontmatter," which has been false since the semantic-recall layer shipped and loads into every session as an always-on instruction *not* to use a facility `wiki-context` step 2 calls by default. Now states the actual relationship: the link graph and frontmatter are retrieval; recall is an optional, derived lens over the same markdown that points at which pages to open and never replaces the map.

## [1.54.5] — 2026-08-12

Patch — consecutive sessions no longer re-file the same repo block. Backwards-compatible; the window keeps its meaning and no capture is lost.

### Fixed
- **The capture window is a flat lookback while the hook fires per session, so the buffer grew as (sessions × repos in window) rather than as work done.** Two sessions ending inside one window both look back over the whole of it; three captures over two repos produced six identical blocks and three distinct facts. Reported from the work-boundary vault. `Proposal: rag-capture-window-is-a-flat-lookback-while-the-buffer-is-filed-per-session`
  - **Every block was true and the attribution was not.** A block filed under a session's timestamp reads as a record of *that* session while describing a previous one's work — into a buffer `SCHEMA.md` names as distillation input and `rag-build` indexes.
  - **A repo block identical to the newest one already recorded is no longer appended**; the session names it on an `unchanged since <ts>` line instead. That answers the reporter's own objection to this shape — it keeps "a session happened here" true at one line rather than a duplicated block — and the line carries repo/branch/sha, so it still reads correctly after the block it refers to has been pruned.
  - **Declined: making the window "since the previous capture".** The report named the wrinkle and it is decisive here — that boundary is **global** while the unit is per-session, and peer sessions are a shipped feature, so whichever session ends first claims the interval and a long session ending later reports a window shorter than its own life. Over-capture is noise; under-capture loses the session the user just had, which is the direction this engine already settled in the dirt-window fallback.
  - **Degrades safely under concurrency**: two sessions may both read the buffer before either writes, and the worst case is the duplicate block that used to be the only case — never a lost one.

## [1.54.4] — 2026-08-12

Patch — the engine's own maintenance sweep no longer leaves the footprint its capture reads as "the operator worked here". Backwards-compatible; no migration.

### Fixed
- **`upkeep.sh sync-clones` stamped every clone it manages with a fresh `FETCH_HEAD`, and the next capture recorded all of them as worked.** `rag-capture.sh` selects a repo when it sees a fetch or checkout inside its window, because a session spent *reading* a repo writes nothing else; the sweep performs that identical filesystem action on every clone, for maintenance. Reported from a consumer vault on the other side of a boundary, reproduced here at v1.54.2. `Proposal: rag-capture-fetch-clause-selects-repos-the-engine-itself-fetched`
  - **Fail-open, into the worst possible destination.** The capture exits 0 and writes a well-formed block asserting work happened in a repo nobody opened, and that buffer is distillation input *and* indexed for recall — so the false association is retrieved later as evidence. A session asking "what was I working on" gets the answer the maintenance verb produced.
  - **The same trap v1.54.0 rejected the index mtime for**, one verb further out: a tool perturbing the signal another tool reads as evidence. There the capture perturbed its own; here a sibling verb perturbs it from across the engine.
  - **The fix belongs in the writer, not the reader.** Nothing in `FETCH_HEAD` distinguishes a fetch by a person from a fetch by a tool, so the reader cannot tell — but the tool knows exactly what it did, and now restores the timestamps it disturbed on every path out of the fetch, including the one that fast-forwarded. Content is untouched: a reflog entry the sweep causes stays in the reflog, honestly; only the *timing* footprint goes back. A clone with no reflog at all gets one dated to its own last head change rather than to now.
  - **The clause's meaning is now stated rather than implied: it detects ACCESS, and the commit clause detects CHANGE.** The reporter's alternative — require the fetch to have brought something back — reads as the stricter test and would have deleted the case the clause exists for, since reviewing an already-current repo produces a no-op fetch. Declined for that reason, with the reasoning recorded in `SCHEMA.md` and beside the code.
  - **Two boundaries stated instead of left to be discovered.** A consumer's own `fetch --all` sweep is *not* covered and cannot be — its footprint is identical to access by design, and the engine answers only for the verbs it ships. And a fast-forward that brings a genuinely recent commit still selects the repo, which is the change clause telling the truth about a repo that moved.

## [1.54.3] — 2026-08-12

Patch — every vault walk now goes through one shared exclusion, so no tool reads (or writes) another session's worktree as if it were vault content. Backwards-compatible; no migration.

### Fixed
- **Four of the five tools that walk a vault descended into `.worktrees/`, treating full checkouts of OTHER BRANCHES as vault pages.** The isolation feature puts them inside the vault directory by design; the walks never accounted for it, and only one of the five pruned it — which is what showed the list was meant to include it. `Proposal: vault-walks-descend-into-the-worktree-root`
  - **Measured with one worktree open (179 markdown files beneath it):** `verify-status.sh` listed every repo page twice and counted both, the duplicate reporting *that branch's* state; `lint.sh` ran its per-page gates (boundary, provenance, clean-tag) against a tree the commit was not about; `lint-memory.sh`'s slug set made a `[[link]]` resolve because some other branch had the target — fail-open on the dead-link check; and `crossover.sh`'s reference sweep would have **rewritten files inside a checkout its session did not author**, which is the write-side instance and the reason this is not cosmetic.
  - **Why it survived:** none of it reproduces in a quiet vault. The affected runs are exactly the ones made during a session that took isolation, and the numbers change back when the worktree is retired.
  - **One list, not five.** `VAULT_SCAN_SKIP_DIRS` plus `vault_pages` / `vault_grep_excludes` live in `wiki-root-lib.sh`, and every walk calls them. Adding the missing name to four private lists would have left the tool nobody has written yet to copy whichever list it happened to see — four copies drifting apart is what produced this.
  - **`lint-docs.sh` gains a fifth check** that fails on any hand-rolled vault walk in `bin/`, on a recursive vault grep without the shared excludes, and on the Python indexer's own `SKIP_DIRS` drifting from the shell list. Both failure modes were verified red-before/green-after rather than assumed.
  - **`rag-build.sh` now names `.worktrees` explicitly** although its recursive glob already skipped dot-prefixed directories: that immunity is accidental and would end the day the directory is renamed without its dot.

## [1.54.2] — 2026-08-12

Patch — the run that adopts a release now applies with **that release's** updater instead of the previous one. Backwards-compatible: no migration, no adoption step, and an update's outcome is unchanged apart from one line naming which copy did the applying. `UPDATE_REEXEC=0` restores the old behaviour.

### Fixed
- **`update.sh` advanced the pin and then kept running its own pre-update text, so a change to `update.sh` never applied to the run that adopted it.** The checkout happens in the very checkout the script is executing from: `git checkout` renames a temporary file over the path, so the path gets a new inode while the running shell keeps its descriptor on the old one, and the whole apply half — adopt, the RAG re-sync, the repo-page provenance, every printed remedy — ran the previous version's code. `Proposal: update-applies-the-pre-update-copy-of-itself`
  - **Fail-open, and self-referential.** Nothing was corrupted and the exit status was 0, but the run reported adopting a version whose behaviour it did not use. What that hides is specific: a defect *in `update.sh`* is not exercised by the run that installs its fix, so the operator meets the bug one more time with the release notes in hand saying it was fixed. v1.54.1 was exactly that — its own repo-page fix did not apply to the run that adopted it.
  - **The script now runs in two phases**: ADVANCE checks out the new tag, then hands the rest to the copy it just checked out, through a single re-exec guarded by `UPDATE_CONTINUE_FROM`. The child does no fetch, no comparison, no checkout and no further re-exec, so the depth is 1 by construction and there is no event a child can re-trigger — a bounded hand-off, not the shape the hard safety rule forbids.
  - **It is `bash -n`-checked first, and falls through rather than exec'ing on failure.** The pin is already advanced by that point, so a release whose `update.sh` does not parse would otherwise strand a half-updated vault with no apply phase at all; the old text is a worse applier than the new one and a far better one than none. It says so loudly when that happens.
  - **A stale applier is never silent again.** `UPDATE_REEXEC=0` keeps the pre-v1.54.2 behaviour for anyone who needs it, and any run whose apply phase came from the older copy now prints which copy acted.
  - **Not a mid-run splice**, which is what this looked like and is not: an in-place rewrite of a running script *does* splice — a control fixture died with `unexpected EOF while looking for matching '"'` — but a rename does not, so no statement was ever skipped or garbled. The two cases are indistinguishable from the output, which is why both directions were measured before anything was designed.
  - **One last time**: the release carrying this fix is itself adopted by the *old* `update.sh`, which cannot re-exec. The hand-off starts working from the release after it.

## [1.54.1] — 2026-08-12

Patch — three defects intaken together, all reported from a consumer vault running v1.53.0/v1.54.0, all reproduced at HEAD before anything was designed. Backwards-compatible: nothing to migrate and no adoption step, though `update.sh` now *defers* a repo-page write in a state where it used to write one, which a vault with isolation on and no worktree open will see.

Two of them are the *same* defect in different scripts — an assignment from a pipeline that may legitimately match nothing, under `set -euo pipefail` — which is now the third and fourth instance of that shape in this engine. The third is a tool creating the state its own gate exists to refuse, then printing "turn the gate off" as the remedy.

### Fixed
- **`lint-memory.sh` stopped at the first note with no wikilinks, so every note sorting after it went unchecked and the truncated report read as a clean one.** `grep` exits 1 on no-match, `pipefail` carried that out of the pipeline, and `-e` aborted the assignment mid-loop. Zero wikilinks is a state the script already knows how to report — the next line counts zero and raises the error — so the fix lets the assignment survive rather than turning a valid finding into a refusal. `Proposal: lint-memory-aborts-silently-on-a-note-with-no-wikilinks`
  - **Fail-open despite exiting non-zero**: a lint already exits 1 whenever it finds an error, so the status carried no news. What the abort removed was the summary line — the only statement of how many notes were checked — leaving a shorter report with fewer findings and no message, which is indistinguishable from a vault that got cleaner. The note that silenced the linter was itself a note the linter wanted to complain about.
  - **The class is now covered, not just the instance.** A run that dies before its own summary says so on stderr and names the last note it reached. Both prior instances of this shape ended a run early while every printed line said success; a check that the run reached its summary catches the next one whatever causes it.
- **`rag-capture.sh` hung forever when stdin was an open pipe.** `[ -t 0 ]` guards the terminal case and a closed pipe reaches EOF on its own, but an open pipe with no writer that ever closes it fails the tty test exactly as a genuine hook payload does — the ordinary state under a supervisor, a cron wrapper, or a surrounding pipeline. The read is now bounded by `RAG_CAPTURE_STDIN_TIMEOUT` (default 2 seconds) and a timeout means *no payload*, falling through to the `--repo`/`$PWD` path that already existed. `Proposal: rag-capture-blocks-forever-when-stdin-is-an-open-pipe`
  - **Worse than either failing or refusing**: there is no exit status to read, because there is no exit. The wired SessionEnd path is unaffected — the harness writes the payload and closes — so the exposure is every caller the engine does not write, and a hook that hangs holds up whatever waits on it.
  - **CI could not have caught it, and now can.** A runner hands each step an stdin that reaches EOF, so the environment the tests run in is the one environment where the bug cannot appear; the new gate supplies the missing state with a fifo held open by a writer that never closes.
  - The cheaper option — document that callers must redirect, and add `</dev/null` at the wiring sites the engine controls — was rejected: it leaves the hazard armed for every caller the engine does not write, and the failure it produces is a hang, the hardest kind to attribute back to its cause.
- **`update.sh` wrote a tracked repo page into canonical whenever no worktree happened to be open, and the vault's own guard then refused the only commit that would land it.** v1.52.0 correctly split the pin from the page, but keyed the page deferral on linked worktrees *existing*. Isolation being configured and a worktree being open are different states, and between sessions the second is false while the first stays true — so an ordinary vault with nothing open got the page staged in the one tree that cannot commit it, with `WIKI_WORKTREE=0` printed as the remedy: the workaround v1.52.0 removed for the pin, reappearing one component over for the page. `Proposal: update-writes-a-page-canonical-refuses-when-no-worktree-is-live`
  - **The deferral now asks whether the CALLER can commit what is written**, via `canonical_commit_gated` in `wiki-root-lib.sh` — isolation on, and a gate armed for that checkout, resolved the way git resolves it per checkout. The two runs (worktree open, none open) no longer differ on something the caller never asked about.
  - **Not by widening what `guard` permits**, which the reporter asked for explicitly and which is right: the page is ordinary tracked content, and staging it in a shared tree is the exact clobber the guard exists to prevent. The fix belongs on the writer's side.
  - **A vault that never wired the gate is unaffected** — it can commit in canonical, so nothing is deferred away from it. The predicate reports on the gate's presence rather than on which checks a vault's own hook runs: erring toward deferral costs a printed instruction, erring the other way stages a change in a tree that cannot commit it.

## [1.54.0] — 2026-08-12

Minor — three fail-open defects in the hook-wiring and auto-capture path, all reported from a consumer vault and all intaken together. Adopt with `bin/adopt.sh` or `update.sh`; no migration.

Minor rather than patch because two consumed components change what they *do*, not just what they get right: `ensure-hook.sh` gains a duplicate report it never had, and `rag-capture.sh` changes which repos a workspace scan selects. Nothing needs migrating, but a consumer will see both.

The three share a shape worth reading together. Every one of them **succeeded and printed success** while doing the wrong thing — a hook wired twice, a capture that stopped forever, a capture that recorded the wrong repos — so none was discoverable from the tool's own output, and each surfaced only as a downstream symptom that looked like something else. Duplicated wiring read as duplicated *content*; a permanently-dead capture read as a run of quiet sessions; a mis-selected repo read as a memory of work happening somewhere it did not.

**In two of the three, the obvious repair would have been worse than the defect**, which is the argument for reproducing before designing rather than implementing the report:

- Silencing `rag-capture.sh`'s abort would have reached a dead `BOUND="personal"` fallback on the next line and stamped a *guessed* boundary onto every capture file — dropped from recall silently by the cross-boundary filter. Refusing loudly is the fix; defaulting is the trap.
- Dropping untracked-only dirt from the touch test — the cheap option the report offered first — would have stopped capturing a brand-new project's first session, which is all untracked and has no commit to be selected by instead.
- The index mtime looks like the better access signal and was rejected **on measurement**: the scan runs `status --porcelain` on every child repo, which rewrites a stale index, so the first capture would stamp every repo as just-accessed — the reported symptom again with a new cause.

The reporter's suggested fix was adopted as written in one case of three; in the others the observation held and the prescription did not.

**Two things to check by hand after adopting**, because neither fix can repair state it did not create. Existing duplicate hook entries stay until a human removes them — the new report is what will surface them, and it will appear on machines that look fine today. And if your vault has ever moved, been renamed, or been re-cloned to a different path, verify the wired capture hook: the refusal only helps from the next session end onward, and a capture that died months ago left no artifact to notice missing.

### Fixed
- **`lint-docs.sh`'s own header undercounted its checks** — it said "Two cheap, deterministic checks", listed three, and ran four; the fourth (v1.51.0's worktree-names-canonical gate) existed only as a numbered section in the body and in the success line. Comment-only, so untagged. Found by a `verify` pass on a consumer's engine page, which had the count right at four and was checked *against* this header — the direction that catches a source defect rather than propagating it.
- **`ensure-hook.sh` wired the command into EVERY matching entry, so an event holding two entries that share the matcher ran the hook twice.** The guard asked `any(…)` — does one entry already have it — and the writer answered with `map(…)`, which visits all of them; with an empty matcher that is every entry omitting `.matcher`, the ordinary shape for an event that takes no matcher. Reported from a consumer vault, reproduced at HEAD. `Proposal: ensure-hook-duplicates-across-matcher-groups`
  - **Fail-open, and self-concealing in three layers.** The write printed its single success line, `--check` afterwards printed nothing, and re-running — the natural way to confirm wiring — was a silent no-op that read as confirmation. What surfaced it was the hook's own effect happening twice, which reads as duplicated *content*, not duplicated wiring.
  - **The writer now resolves the index of the first matching entry and modifies only that index.** Still strictly add-only: the append target is one entry, and no existing hook is edited or removed. The reporter's hypothesis and the mechanism agreed here, which is not the usual case.
  - **The second half of the report is accepted too: `--check` now has something to say about a count greater than one**, on stderr, in write mode as well — a duplicate from *any* source (a hand edit, a second tool, a pre-fix script) is now reportable instead of indistinguishable from correct wiring. It reports and never repairs, because removing an entry is the one edit an add-only tool must not make, and guessing which of the user's two entries is redundant is exactly that edit.
  - **The count reuses the guard's coverage predicate rather than a second one**, which is what keeps it from becoming noise: entries under *disjoint* matchers (`startup` beside `resume`) both hold the command and are correctly silent, since no single event instance matches both. The documented partial-overlap append is reported, and that is right — a `startup` entry beside a `startup|resume` entry genuinely does fire twice on startup. One predicate, one definition; the guard and the writer disagreeing about their own question was the whole defect.
- **`rag-capture.sh` aborted with nothing on either stream when `WIKI_PATH` pointed at a directory that exists but is not a vault** — so a SessionEnd hook left behind by a vault that moved, was renamed, or was re-cloned to a different path on a second machine stopped capturing *permanently* and said so nowhere. The boundary read was a `grep` with stderr suppressed under `set -euo pipefail`: grep exits 1 on no-match and 2 on a missing file, `pipefail` propagated that status out of the command substitution, and `-e` aborted the assignment. The neighbouring missing-directory check one line above printed `error: no vault at <path>`; this case printed nothing at all. It now refuses the same way, naming both the file it looked in and the declaration it wanted. Reported from a consumer vault. `Proposal: rag-capture-aborts-silently-when-wiki-path-is-not-a-vault`
  - **Check your wired hook by hand if the vault has ever moved** — this fix cannot tell you that it was already broken. A hook carries an absolute path, its exit status and stderr are read by nobody, and the only artifact is a buffer that quietly stops growing. There is no file to notice missing and no error in any log, so a capture that died months ago is indistinguishable from a run of quiet sessions. The refusal only helps from the next session end onward.
  - **The refusal is loud rather than lenient because the obvious repair would have been worse than the bug.** A `BOUND="personal"` fallback sat on the very next line, dead code reachable only if the abort were silenced — and reaching it would have stamped a *guessed* boundary onto every capture file. `rag-build`'s cross-boundary filter then drops a mis-stamped page from recall **silently**, which is the failure `lint-docs.sh`'s hardcoded-boundary gate already exists to prevent. A block under the wrong boundary is worse than no block, so a target with no readable declaration is refused rather than defaulted.
  - **The boundary is now asked of the vault** via `bin/vault-boundary.sh` — the engine's single place for that question — instead of by a fourth private `grep` that took the first `boundary:` on any line, including one merely mentioned in prose.
- **Workspace capture recorded repos nobody had opened, every session, and missed the repo the session was about.** At a workspace root the scan selected a child repo when its working tree was *dirty* — a persistent property, not a session-scoped one. An untracked directory some tool creates and nobody commits made its repo "touched" on **every** run from then on: the same blocks, indexed for recall, forever. Meanwhile a session spent reviewing another repo — fetches, a diff read end to end, a review posted — recorded nothing, because that repo's tree was clean and its newest commit was outside the window. Fail-open: the capture printed success and produced a well-formed block asserting the work happened somewhere it did not. Every clause is now bounded by `RAG_CAPTURE_SINCE`. `Proposal: rag-capture-touched-heuristic-is-not-session-scoped`
  - **Dirt is aged, not merely detected** — a working-tree entry selects its repo only if that entry changed inside the window. Deliberately *not* the cheaper "ignore untracked-only dirt": a brand-new project's first session is all untracked and has no commit to be selected by instead, so that fix would have lost the most memory-worthy session there is. The same aging fixes the half the report did not name — a repo left with a *modified tracked* file for weeks was equally unbounded in time.
  - **Read-only work is now partly visible, and only partly** — a fetch (`FETCH_HEAD`) and a checkout, switch, reset or pull (the `HEAD` reflog) select a repo whose tree is clean, which covers the reported review session. **Work that only reads still does not:** `git log`, `git show`, `git diff`, `cat-file` and reading files were each measured to write nothing at all, so a session spent purely reading a clean repo with old commits is still missed, and no value of `RAG_CAPTURE_SINCE` reaches it. That is a limit, not an oversight — `SCHEMA.md`, the script header, and the workspace no-activity message now name it instead of promising "each repo you touched", and point at `--note` or capturing from inside the repo.
  - **The index mtime was tested and rejected**, though it looks like the better access signal: this script runs `status --porcelain` on every child repo, which rewrites a stale index — so the first capture after wiring the hook would stamp every repo in the workspace as just-accessed. That is the reported symptom again with a new cause.
  - **If neither form of the window arithmetic is available**, `date -v-<N>H` and `date -d '<N> hours ago'`, the age test is skipped and any dirt counts again. Over-capture is noise; under-capture loses the session, so the fallback goes that way, and CI pins the direction with a `date` that supports neither.

## [1.53.0] — 2026-08-11

Minor — `checkpoint` §3's confirm clause is scoped to the case it protects. Adopt with `bin/adopt.sh` or `update.sh`; no migration.

### Changed
- **The prune confirm now attaches to *discarding*, not to pruning.** §3 mandated pruning promoted `raw/sessions` blocks and then closed with "confirm before removing", so a consumer following it literally ended every checkpoint asking permission to delete a block whose keeper was already in `log.md` — a question with no decision in it, since promotion is where the judgement happened and the spent copy decides nothing. §3 now names three states and confirms only the third: already promoted (prune unasked), worth keeping but unpromoted (promote it, which makes it the first case), and not worth keeping at all (a discard — unrecoverable, so confirm). `Proposal: checkpoint-prune-confirm-scope`
  - **The invariant is untouched.** "Never delete content you haven't first promoted" reads exactly as before; what changed is which case the confirm covers. The intake review caught the draft getting this backwards — it had attached the confirm to unpromoted content, which reads as a confirm-gated route to deleting uncaptured work and would have *weakened* the rule above it while appearing to tighten it.
  - **The two prune targets now get different defaults, because they differ in how mechanically "promoted" can be told.** A `raw/sessions` block is promoted when its keeper is visibly in a tracked page — near a lookup, so decide it in-session. A native memory note is promoted when its *content* is captured, which is a judgement about equivalence: unasked when you wrote both texts this session, confirmed when relying on an earlier session's claim.
  - **A backlog is now a reportable symptom rather than a bigger confirmation.** Many blocks, or blocks spanning sessions, means the prune stopped running — the observable the v1.42.0–v1.51.0 wrong-tree defect never produced while it reported success for nine releases. A prompt answered the same way every time is camouflage for that, because "nothing to prune" and "the prune is broken" both end the turn quietly.
  - The prune marker is now specified rather than assumed: a one-line `_(pruned <date>: …)_` in place of the removed block, so a buffer records its own history and a consumer with no such convention is not told to follow one.

## [1.52.0] — 2026-08-11

Minor — two fail-open defects fixed, both reported from a consumer vault, and both the same shape one layer up from v1.51.0's: a tool that gives the reader an instruction only *someone else* can carry out. Adopt with `bin/adopt.sh` or `update.sh`; no migration.

`guard` gains a permitted case and `update.sh` changes which tree it writes, which is why this is minor rather than patch. The pair is worth reading together: in both, the engine already knew the right answer somewhere in its own source — `vault-worktree.sh` mandates the convention `update.sh` broke, and `engine-proposal.sh`'s comment calls the edit `rag_deps_check.py` was prescribing "the time bomb the skill exists to warn against". Neither defect needed new knowledge, only for one tool to consult what another already documented.

### Fixed
- **`update.sh` no longer writes tracked vault content into the shared checkout, and its printed remedy is one the engine's own gate accepts.** Two defects in one tool, reported together from a consumer vault. It staged the pin in canonical and printed `git commit -am "Bump engine to <tag>"` — which `vault-worktree.sh guard` refuses, so the documented route was unfollowable and its only workaround was `WIKI_WORKTREE=0`, i.e. turning isolation off for the whole command to land one legitimate commit. Separately, for every `repos/*.md` documenting the engine, it **rewrote and staged tracked content in canonical** while a session worktree was live: fail-open, and visible only to a *different* session, later, as content it did not author appearing in its staging area. `Proposal: update-writes-canonical-against-the-worktree-convention`
  - **The two halves want different trees, and the fix says so.** A submodule pointer is a gitlink and `git worktree add` never populates a submodule, so the pin can only be committed in canonical. A repo page is ordinary tracked content, which is exactly what worktrees protect.
  - **`guard` now judges the STAGED SET rather than the tree** — a commit staging only gitlinks is allowed, anything staged beside it still refuses. Same path-precision, and the same reasoning, as the v1.42.0 dirty-check: a gate that is always red gets bypassed, and the bypass here was global.
  - **The page is written where the caller will commit it** (`resolve_wiki_root`), and when they stand in canonical with live worktrees present it is **not written at all** — the intended `ref`/`sha`/`ingested` values are printed to apply on the branch instead. A vault with no worktrees, or `WIKI_WORKTREE=0`, is unaffected, which CI asserts.
  - **The `-am` was the defect, not a detail**, and the sweep found it in two more places the report did not name: `engine-version.sh` and the **session banner** — the most-read of the three. All now print `commit engine -m`, and CI fails the build if any tool reintroduces a `-am` pin-bump instruction.
- **The pinned-dep remedy now addresses the reader who can act on it.** `rag_deps_check.py` printed *"pinned deps with newer releases (bump rag-requirements.txt)"* to both of its callers, and only one of them can obey it: in an engine checkout that file is an ordinary tracked file, while in a consumer vault the same path is inside the **pinned `engine/` submodule**. So one tool instructed the edit that another tool's own comment calls "the time bomb the skill exists to warn against". Fail-open — every step of following it succeeds. Reported from a consumer vault. `Proposal: rag-deps-remedy-tells-consumers-to-edit-the-pinned-submodule`
  - The remedy is now **detected, not configured**: `pinning_superproject()` asks git for the requirements file's `--show-superproject-working-tree`, so a pinned submodule gets the upstream route (raise it through `engine-proposal`, or bump it in an engine checkout and cut a release) and an engine checkout — including the `freshness.yml` cron — keeps the existing wording. No caller passes a flag, because two callers deciding separately is how the two readings drift apart again.
  - **The reporter's open question is answered, and it moves the severity in both directions.** A local edit inside the pinned submodule is *not* silently reverted. Measured: when the new release **touches** the file, `git checkout` refuses (`local changes would be overwritten`) and `update.sh` aborts under `set -e`, so the edit **blocks the consumer's next engine update**; when the release does **not** touch it, the edit is carried across intact and the consumer's pins quietly disagree with the engine's. Both outcomes are named in the new wording, since "it will be reverted" would have been a false explanation of a real problem.
  - Outside a repository, or with git unavailable, it degrades to the generic wording rather than to no remedy. CI reinstates the pre-fix state and requires all three assertions to go **red**.

## [1.51.1] — 2026-08-11

Patch — two pinned embedder dependencies move, nothing else. Adopt with `bin/adopt.sh` or `update.sh`; `rag-setup.sh` re-syncs the venv, and no re-index is needed because the vectors are unchanged.

### Changed
- **`scaffold/rag-requirements.txt` bumps two pins**, one per commit so a bad bump stays bisectable: `numpy==2.5.2` (was `2.5.1`) and `huggingface_hub==1.27.0` (was `1.26.0`). `doctor.sh` reports these on every consumer session and nothing automates them — `dependabot.yml` declares only the github-actions ecosystem — so a standing advisory nobody acts on is how the whole freshness section learns to be ignored.
  - **numpy is a compiled wheel, so the hazard this file's header names does apply and was checked rather than assumed:** cp312, cp313 and cp314 `macosx_14_0_arm64` wheels all exist, so no consumer in the supported 3.12–3.14 range falls back to building from source. `fastembed==0.8.0` asks for `numpy>=2.3.0` on 3.14, `>=2.1.0` on 3.13 and `>=1.26` on 3.12.
  - **`huggingface_hub` is pure Python** (`py3-none-any`, `requires_python >=3.10.0`), so that hazard does not apply to it; `fastembed` asks for `huggingface-hub>=0.20,<2.0`.
  - Verified on Python 3.14.6, each set in its own fresh venv: `pip check` clean both times, and a bge-base embed of known text returns the documented 768-dim unit vector — component-for-component identical to the pre-bump result, which is the check that says the *embeddings* did not move, not merely that the install succeeded.

## [1.51.0] — 2026-08-11

Minor — two fail-open defects fixed, both reported from a consumer vault, and both the same shape: a step that reads the **wrong tree** and reports success for finding nothing there. Adopt with `bin/adopt.sh` or `update.sh`; no migration.

The pair is worth reading together. v1.50.0's pair was about which tree a tool *writes*; this one is about what a session can *see*. Staleness that collides is loud — a conflict on an appended-to page, and the base gets questioned. Staleness that hides content is silent, because the search that misses it exits 0 with no output, and "nobody has written this yet" is an ordinary thing for a vault to be true about. Both defects below were invisible for weeks for exactly that reason.

### Fixed
- **`ensure` now says when the base it hands back omits work that only canonical `main` holds.** It cuts a session worktree off `origin/main`, and a vault whose `main` carries commits that were never pushed — the ordinary commit-now-push-later habit, which re-arms on every subsequent `ensure` — got a worktree missing that work, with `created … off origin/main`, exit 0, and genuine isolation. No fetch can surface it: the commits exist only locally. The damage lands on everything the session *reads* before it writes: a first-thing survey for prior coverage returns nothing, the session concludes the topic is new, and the duplicate it writes reconciles as **content** rather than as a conflict. `Proposal: ensure-fresh-cut-ignores-local-main`
  - `warn_if_local_main_ahead` names the distance and the rebase command on all three paths that hand a worktree back — the fresh cut (reported), the reattach (whose `level with $base` is a positive claim about a ref that lags canonical `main` by construction), and the reuse (where no fetch age helps either). Silent when the count is zero or the ref cannot be resolved, so the warning stays worth reading.
  - **The wording names reads.** The existing stale-base warning speaks of merge-time conflicts, which is the failure mode that does *not* apply here; a consumer told only about merges has no reason to rebase before surveying.
  - **Base selection is deliberately unchanged.** Cutting off local `main` instead — the reporter flagged rather than recommended it — would put never-pushed commits on every `wt/*` branch, changing what `ensure` promises and what `gc`'s containment test reasons about, to buy nothing the warning does not. `integrate` already reconciles local `main`, so committed work was never at risk.
  - CI asserts the warning, its read-facing wording, the remedy, that the base is *not* quietly re-pointed, and that a level base stays silent.
- **`checkpoint`'s capture-buffer prune now names canonical, so it can actually reach the buffer.** `raw/sessions/*.md` has been git-ignored since v1.42.0 — correctly, since `rag-capture.sh` writes it at SessionEnd when the session worktree is already gone. But §0 says to make all edits against `$WORK` and §3 named no tree, so the prune inherited the worktree, where a git-ignored path cannot exist. It found `.gitkeep`, truthfully reported nothing to prune, and exited clean while the buffer grew for five weeks in one vault. Unobservable after the fact, too: git-ignored growth appears in no `git status`, no diff, and no gate. `Proposal: checkpoint-prune-reads-a-tree-that-cannot-hold-the-buffer`
  - §3 now names canonical `$WIKI_PATH`, mirroring §5's `.rag/` wording, and states that an empty `raw/sessions` in `$WORK` is what the *wrong tree* looks like rather than evidence of an empty buffer. The prune needs no commit and no integrate: untracked content produces no git change, so it cannot dirty the tree or deadlock a peer.
  - §0's blanket rule carries an explicit **carve-out** for git-ignored per-machine state, so the next step added to the skill does not inherit the same wrong default.

### Added
- **`lint-docs.sh` fails any worktree-taking skill that aims a step at git-ignored per-machine state without naming canonical `$WIKI_PATH`.** The class sweep behind the fix above came back narrow — `checkpoint` is the only skill that takes a worktree, and its `.rag/` step was already correct — so rather than leave the rule as prose it is made mechanical, derived from `scaffold/gitignore.tmpl` so a new ignored path is covered the day it is added. **No presence test could do this job**: "missing" is exactly what the wrong tree looks like, so whether the step *names* the tree it means is the only checkable signal. CI reinstates the defective shape and requires the gate to go red on it.

## [1.50.0] — 2026-08-01

Minor — two fail-open defects fixed, both about a tool resolving the WRONG working tree, and in opposite directions. Adopt with `bin/adopt.sh` or `update.sh`; no migration.

The pair is worth reading together: `resolve_wiki_root` picks the tree a tool **writes** (the session worktree the caller commits from), while `resolve_seam_file` finds machine-local input a tool **reads** (the canonical checkout, the only tree a git-ignored file can live in). One rule for both would have been wrong for one of them, which is why they are separate functions rather than a setting.

### Fixed
- **A gate whose rules live in a git-ignored per-machine file is no longer silently unarmed on every commit.** `lint.sh`'s foreign-boundary gate read its patterns from `$WIKI/<file>`, where `$WIKI` is the tree being linted. That file is git-ignored *by design* — tracking the identifiers a vault must reject would commit the very strings the gate exists to keep out — and a git-ignored file is structurally absent from every linked worktree. Since `pre-commit` lints the **worktree** and `vault-worktree.sh guard` refuses canonical commits, every commit an adopted vault makes was gated by a gate reading its rules from the one tree that cannot hold them. It printed `not armed` and exited 0, so a deliberately armed vault and an unconfigured one produced identical output, and vault CI could not backstop it either — a fresh clone has no copy of an ignored file. Fail-open, on a boundary gate. Found while reviewing the generator report below, and separate from it: the two want **opposite** trees. `Proposal: per-machine-gate-config-resolved-from-worktree`
  - Seam files are now read through `resolve_seam_file` (`bin/wiki-root-lib.sh`): present in the linted tree it wins, and when it is **absent *and* `git check-ignore` says the tree deliberately ignores it**, the canonical checkout supplies it. Applied to `lint.sh` (the gates seam + the foreign-boundary patterns), `lint-links.sh` (the seam + external-refs), and `lint-summary-volatility.sh` (the seam + the marker list).
  - **Gating the fallback on ignored-ness rather than mere absence is the load-bearing part.** "Absent from the linted tree" equally describes a tracked file a branch legitimately deleted, and a file a tool is about to *create* — the summary baseline is written by `--seed-baseline`, so resolving it to canonical would write outside the branch and dirty a tree other sessions share, which is exactly the bug the generator fix removed. That file is therefore deliberately left resolving to the linted tree, with a comment saying why.
  - Absent from **both** trees still reports `not armed` rather than passing quietly, which was already the rule for this gate and stays it.
  - CI reinstates the pre-fix lookup and requires the armed-gate assertion to go **red**; it also asserts the ignored-vs-tracked distinction against the resolver directly, and that `--seed-baseline` still writes the linted tree and never canonical.
- **The index generators now write the working tree they are invoked from, not the machine-global `$WIKI_PATH`.** `gen-projects-index.sh` and `gen-skills-index.sh` resolved their target as `WIKI="${WIKI_PATH:-}"` and never consulted cwd, while `vault-worktree.sh` exists precisely so a writing session never touches that shared canonical checkout — so the two features contradicted each other, and a bare invocation from inside a session worktree regenerated **canonical** `index.md` with exit 0 and a success line naming the wrong tree. Two consequences: the regenerated index landed *outside* the branch whose page edit required it, so a pull request changing a project's `summary:` could omit the index update that summary demands; and the shared tree acquired an uncommitted modification nothing asked for, which a concurrent session's `git add -A` sweeps into a foreign commit — the exact clobber worktrees were introduced to prevent. Reported from a consumer vault. `Proposal: generators-resolve-wiki-path-not-session-worktree`
  - Resolution is now, in order: an explicit `--wiki`, then cwd's working tree **when it is a different working tree of the same repository** as `$WIKI_PATH`, then `$WIKI_PATH`. The same-repository test compares `git rev-parse --git-common-dir`, not `--show-toplevel`: engine development happens inside *other* repositories with `$WIKI_PATH` still exported, and retargeting on the toplevel alone would try to generate a vault index into whichever repo the caller happened to be standing in.
  - A retarget **announces itself on stderr**. Silence is what made the original bug fail open — it reported success naming a path the caller was not committing from, and that read as ordinary success.
  - `--wiki "$WIKI_PATH"` preserves the old behaviour from anywhere, so the escape hatch is preserved rather than removed. Callers that already pass `--wiki` (the `pre-commit` hook via `lint.sh`, `new-wiki.sh`, the `checkpoint` skill) are unaffected, as are cwd outside any repository, cwd in an unrelated repository, and cwd in canonical itself.
  - Shared as `bin/wiki-root-lib.sh`, and deliberately **not** adopted by two families: the RAG tools (`.rag/` is untracked and exists only in canonical) and the machine/engine-wiring tools (`engine/` is a submodule, which `git worktree add` never populates). Retargeting either would not fix a bug; it would invent one.
  - CI reinstates the pre-fix resolution and requires the assertion to go **red**, then covers the escape hatch, the unrelated-repo and non-repo fall-throughs, the unset-`$WIKI_PATH` fail-closed path, and that `--stdout` still needs no vault.

### Changed
- **`scaffold/rag-requirements.txt` pins `huggingface_hub==1.26.0`** (was `1.25.1`). A pure-Python `py3-none-any` wheel with `requires_python >=3.10.0`, so the compiled-wheel-lag hazard governing this file's other pins does not apply, and `fastembed==0.8.0` asks for `huggingface-hub<2.0,>=0.20`, so the resolver has no quarrel with it. Verified with a fresh venv on Python 3.14.6: `pip check` clean, a bge-base embed of known text returns the documented 768-dim unit vector, and `rag_deps_check.py` reports current. One pin moves, which is what keeps a bad bump bisectable. `Proposal: bump-pinned-huggingface-hub-1-26-0`

## [1.49.0] — 2026-07-30

Minor — `integrate` no longer bases work on a stale local `<main>`, and the proposal queue can see pull requests that have not merged yet. Adopt with `bin/adopt.sh` or `update.sh`; no migration.

Carries the previously-untagged `release.yml` changes, which had been parked under `## [Unreleased]` waiting for exactly this: a functional release to ride along with.

### Added
- **`engine-proposal.sh queue` now surfaces pushed-but-unmerged proposal pull requests**, in an `AWAITING MERGE` section listed *before* the merged-and-unreviewed ones — they need a **merge**, not a design review. Arrival stays derived from the merge; nothing writes a ledger row earlier. Between `push` and merge a proposal was visible to the consumer (which reports `SUBMITTED`) and invisible to the engine-dev end, whose only surface reads merged files — and when the proposal comes from a **fork**, merging is something only this end can do, so it could sit indefinitely with both ends behaving correctly. It **degrades loudly**: with no `gh`, no network, or `QUEUE_NO_REMOTE=1`, it says it could not look and warns the list may be incomplete, because a remote section that is quietly empty when it could not check is the same failure one level up. `Proposal: queue-cannot-see-unmerged-proposal-prs`

### Fixed
- **`vault-worktree.sh integrate` no longer rebases onto a stale local `<main>`.** It fetched `origin/<main>` and then rebased onto the **local** ref, so the fetch was never consulted. A vault publishing by branch → pull request → **squash-merge** gets a new object on origin that its local `<main>` is not an ancestor of — so *every* integrate based work on a superseded history and printed `integrated <branch> -> <main>`, leaving canonical divergent and the **next** publication unmergeable, far from the tool that caused it. `integrate` now reconciles canonical with the ref it just fetched before choosing a base: fast-forward when behind; **adopt** origin when the divergence is content-equal (the squash signature) *and* canonical is clean; otherwise refuse with exit 3 rather than silently pick a side. Reported from a consumer vault. `Proposal: vault-worktree-integrate-rebases-onto-stale-local-main`
  - Rebasing onto `origin/<main>` instead — the obvious one-word change — was tested and is **wrong**: local `<main>` is then no longer an ancestor of the rebased branch, so the `merge --ff-only` refuses and the divergence survives, trading a silent success for a misleading "did main move mid-integrate?".
  - The `reset --hard` that adopts origin is gated on a canonical with no uncommitted **tracked** changes, because it would otherwise discard them without complaint. It deliberately does **not** count untracked files: `reset --hard` leaves those alone, so counting them would make the check permanently red in any vault that ever leaves a stray file in canonical — the always-red-check-gets-bypassed failure this repo has fixed twice before. CI asserts the adopt path, the real-divergence refusal, that a dirty canonical refuses with its edit intact, and that an untracked file does not block.

### Changed
- **`release.yml` can be run manually (`workflow_dispatch`), taking the tag as an input.** A push carrying **more than three tags runs no workflows at all** — GitHub's own limit, not an error. Five tags were pushed at once, this workflow never fired, every tag existed on the remote, nothing was red, and the Releases page silently stayed behind; with a push-only trigger there was then no way to run it for the tags it missed, so those releases had to be reconstructed by hand. Dispatch takes the tag explicitly because `github.ref_name` on a manual run is the *branch*, and checkout now pins to that tag so the notes and derived title come from the release's own tree exactly as they do on the push path. Pushing version tags **one at a time** remains the right habit; this is the backstop, and the existing idempotent skip makes re-running a partially-completed batch harmless.
- The dispatch input is validated as a **tag**. Checkout already fails on a ref that does not exist, but it accepts a branch quite happily — and publishing `main` as though it were a version is a worse outcome than a failed run.

## [1.48.5] — 2026-07-29

Patch — the staleness verdict is bold, and the healthy band uses the bright green slot. Adopt with `bin/adopt.sh` or `update.sh`; no migration.

### Changed
- **The staleness verdict is bold on both its paths** — red for a MAJOR delta, amber otherwise. Every coloured element on the row is now bold, so a plain one would read as the exception rather than the calm case. CI asserts both paths and that `NO_COLOR` blanks the fragment.
- **The healthy context band is `92m` (bright green), not `32m`.** Standard green resolves to whatever a theme binds to its dark-green slot, which on several common themes is a muted olive — closer to the dim it replaced than to a signal, which is the whole complaint the original report opened with. `92m` is the palette's high-intensity slot, so a theme cannot mute it into the background. Amber and red stay standard: they already read as escalation, and brightening them would flatten the contrast that separates the two.

## [1.48.4] — 2026-07-29

Patch — the rate-limit element is bold too. Adopt with `bin/adopt.sh` or `update.sh`; no migration.

### Changed
- **`5h limit 81%` renders bold amber.** It is **threshold-gated**, so it appears only when it is already actionable — an element that has earned its place on the row should not then be the quietest thing on it. Still amber, still silent below 80%, which is the property that earns it the space at all. With the context gauge now bold across all three bands, this was the last coloured element left plain.
- CI asserts the fragment is bold **and** still amber **and** still absent below the threshold, so bolding it cannot quietly become "always on screen".

## [1.48.3] — 2026-07-29

Patch — the whole context gauge is bold, not just its calm band. Adopt with `bin/adopt.sh` or `update.sh`; no migration.

### Changed
- **The amber and red bands are bold too.** `statusline-ctx-healthy-band-bold-green` listed this under *Alternatives considered* and rejected it, on the grounds that bolding everything removes the contrast that makes escalation legible. Overridden by the vault owner. The contrast is now purely chromatic — green / amber / red — plus the action text (`— checkpoint soon`, `— checkpoint now`) that the calm band deliberately lacks, which is the more legible of the two signals anyway. Bolding only the calm band had left it as the single unbolded pair on the row.
- CI asserts all three bands are bold, and continues to assert each band's hue separately so an edit cannot quietly collapse two of them into one.

## [1.48.2] — 2026-07-29

Patch — the context gauge's healthy band is bold, as its proposal asked. Adopt with `bin/adopt.sh` or `update.sh`; no migration. Closes `statusline-ctx-healthy-band-bold-green`, now **accepted in full**.

### Changed
- **The healthy band is bold green, not plain green.** v1.48.1 shipped plain, taking the middle the proposal itself offered, on the argument that bolding the *least* actionable state makes it the loudest thing on the row. That argument was the reporter's own — stated deliberately, weighed, and asked for bold anyway — so overriding it was a cosmetic second-guess of a cosmetic proposal with no technical objection behind it. Bold is what was requested and bold is what ships.
- CI now asserts the calm band **is** bold and that the amber and red bands are **not**, so the contrast that carries escalation stays where the proposal put it. `BOLD` is blanked under `NO_COLOR` alongside the existing constants.

## [1.48.1] — 2026-07-29

Patch — a bare `status` sees every local record, and the context gauge is readable in its calm state. Adopt with `bin/adopt.sh` or `update.sh`; no migration. Reported through the queue as `bare-status-ignores-submitted-markers` and `statusline-ctx-healthy-band-bold-green`.

### Fixed
- **A bare `status` reported nothing for proposals submitted through `submit`/`push`.** The slug-collection loop globbed `*.outbox` alone — the *legacy* copy-paste artifact the supported path no longer produces — so the listing enumerated exactly the artifact class that had been retired and ignored the markers the current channel writes. Fail-open: a confident, well-formed *"no proposals"* while submitted markers sat beside it, which is precisely the duplicate-resend trap this subcommand exists to prevent. `*.submitted` and `*.prepared` are included now, deduplicated by slug — prepare-then-push is the normal end state, and reporting it twice would read as two proposals.
- **The empty case names what it actually scanned.** Its caveat explained the *outbox's* per-machine limitation, so it read as "the outbox is empty" and pointed away from the cause. The documented contract already promised markers were included: code and doc disagreed, and the doc was right.

### Changed
- **The context gauge's healthy band is green rather than dim.** Dim was close to unreadable on many themes, so the gauge only became legible once it had escalated to amber — *"everything is fine"* and *"this indicator is not working"* looked alike, and so does the absent case. An indicator meant to be watched passively has to be readable when calm.

### Notes
- **Plain green, not the bold the proposal asked for.** It raised the tension itself, deliberately, and it resolves that way: this row carries escalation by hue and by the action text the calm band lacks, so bolding the *least* actionable state would make it the loudest thing on the row — against the same principle that keeps the rate limit threshold-gated. Green alone fixes what was actually broken. Not made configurable either: a knob for one colour is a setting nobody would find, and the segment path already lets a foreign row style its own.
- Thresholds, wording and truncation are untouched, and CI asserts each band's colour separately plus the `NO_COLOR` trap the reporter flagged — adding a colour constant and forgetting the disable path leaks raw escapes into the row.

## [1.48.0] — 2026-07-29

Minor — concurrent sessions can see that they are on the same project. Adopt with `bin/adopt.sh` or `update.sh`; no migration. Reported through the queue as `concurrent-session-project-claims`, **partially accepted** — the presence layer ships, the mutation-deny tier does not, and the reasons are recorded below and in the queue entry.

### Added
- **`vault-worktree.sh claim <project-slug>`** — declares the project this session is working and names any live peer on the same slug, with how long ago that session was active. `wiki-context` claims the project it loads, so there is no new user-facing step. Bare `claim` reports every claim as `live` or `STALE`. Two collision classes were already covered — vault edits collide as merge conflicts, working trees are isolated per session; the uncovered one is the work performed *outside* version control: investigation both sessions repeat, and commands issued against external systems, where they contend silently with nothing to surface it.
- `peers` gained a `PROJECT` column.

### Notes — what was accepted, and what was not
- **Recorded on the existing lease, not in a new store with a `PreToolUse` heartbeat.** Liveness, staleness and the *provably finished* evidence (a session whose worktree **and** branch are both gone has ended, immediately, without waiting on a clock) are already decided in one place. A second presence mechanism would answer the same question with its own rule, and two mechanisms disagreeing about who is live is worse than no answer. It also costs no write per tool call for information the heartbeat already carries.
- **The state-changing deny tier is rejected for now**, on three grounds. The hook surface is machine-global, so a deny gate fires in sessions with nothing to do with the vault — this engine already holds that containing one surface must not license writing another. The proposal's open question 2 has no sound answer: *state-changing* is not a property of a tool (the same `Bash` tool is also the read-only surface), and a command-shape deny-list is "guessable and will leak", as the proposal says itself. And its recommended answer to open question 3 — allow-with-loud-notice when the claim store is unreadable — means the hard edge disappears exactly when the mechanism breaks, which makes it a notice claiming to be a gate. Ship visibility; design a hard edge from evidence that visibility was not enough.
- **A claim is not a lock, deliberately** — the proposal's own reasoning, kept: it is advisory against an agent whose instruction to check it can be compacted out of context, sessions end by interrupt rather than clean release, and a gate that blocks at the wrong moment trains its user to force past it, which removes the gate entirely.
- **Stale is reported, never reaped silently.** A session that died mid-work is exactly the thing a human should be able to see.
- Cross-machine claims stay out of scope, as the reporter suggested: the record is per-machine and says so.

## [1.47.0] — 2026-07-29

Minor — status-line elements are individually consumable, so a vault with its own row can adopt them. Adopt with `bin/adopt.sh` or `update.sh`; no migration, and nothing about an existing status line changes. Reported through the queue as `statusline-composable-segments`.

### Added
- **`statusline.sh --segment <name>`** — `ctx`, `stale`, `rl`, `model`, `dir`, with `--segments` listing them. Each prints only its own fragment, with no separators; ordering and separators are the row owner's taste, not the engine's. A segment with nothing to say prints **nothing** and exits 0 — an absent, null or non-numeric field yields silence, never a placeholder like `ctx 0%`. `NO_COLOR` is honored and every path exits 0, as before.
- **The composition contract is documented rather than inferred** — stdin is the session JSON the host sends (each invocation reads its own, so a row composing several feeds the payload to each), the empty-output convention, and the exit-0 guarantee.

### Changed
- **The full renderer is now composed from those same segment functions.** This is the property the proposal identified as load-bearing and it is why the feature is worth having at all: a segment path that duplicated the renderer's logic would merely relocate the drift problem. CI asserts the composed row and the full row are character-identical for one payload, so the two cannot diverge unnoticed.
- **`ensure-statusline.sh` still refuses to clobber a foreign status line** — that refusal is correct and is *not* what this changed. What changed is that it now names the alternative. Silence made the refusal a dead end rather than a fork in the road: every element shipped to the status line was permanently unreachable for such a vault, and nothing reported it. The two workarounds available before were abandoning the local row, or hand-copying this implementation into it — a per-machine fork that receives no upstream fix and whose divergence is invisible from both ends.

### Notes
- The status line stays **opt-in** and no adoption step wires one. The proposal deliberately did not disturb that, and neither does this.
- A future element requires no change to a consuming foreign row beyond opting into the new segment name.

## [1.46.3] — 2026-07-29

Patch — `ensure` never hands back a base silently behind the branch it claims to derive from. Adopt with `bin/adopt.sh` or `update.sh`; no migration. Reported through the queue as `worktree-reattach-returns-stale-base`.

### Fixed
- **Reattaching to a surviving `wt/<session>` branch was reported as plain success.** Exit 0, a valid path, and genuine isolation — only the *base* was wrong, and nothing surfaced that until merge time, when append-only pages (a chronological log, a generated index region) conflict deterministically. The reporter's framing of this as **fail-open rather than data-loss** is right, and their retraction of their own first hypothesis — that `ensure` does not fetch — saved the investigation from starting in the wrong place. `ensure` does fetch; `base` was simply not consulted on the reattach path.
- **The squash-merge aggravator was the more valuable half of the report, and it holds.** A vault whose workflow is branch → PR → squash-merge lands the work as a new commit with a different sha, so the branch is retained as still-holding-work and grows staler with every merge in the session — stale precisely *because* the work it held already landed. It is the normal case for a whole class of consumer, not a rare race.

### Changed
- **The reattach path now asks the question `gc` already asks, using the same test.** If the branch contributes no content `origin/main` lacks — judged by content, so a squash merge counts — it is cut fresh off `origin/main` rather than reattached behind it. If it *does* hold work, or containment cannot be determined, it is kept and reattached exactly as before, and the report names the distance (`N commit(s) BEHIND origin/main`), why the branch was kept, and the rebase command. Nothing is ever reset: the reporter's own warning against a naive `reset --hard` is the reason the safe case *deletes and re-cuts* instead.
- **`ensure` also reports drift when it reuses an existing worktree** — the same invariant one case earlier, for a long session whose peers keep landing work. Deliberately without fetching: that is the hot path, so the number can under-report (`origin/main` as last fetched) but never over-report.
- **`branch_contained` is now one implementation, shared by `gc` and `ensure`.** Two copies of "is this branch's work already landed?" would drift, and the subtle half — that ancestry is the wrong test for a squash-merging vault — is exactly the half a second copy gets wrong.

### Notes
- The reporter flagged `gc`'s containment test as possibly needing the same treatment. It already had it (`gc-containment-squash-merge`, v1.44.0): containment is judged by merging into the target and comparing trees. This change reuses that rather than adding a second axis.
- A "could not determine" answer keeps the branch and still reports the distance, so an old git (< 2.38, no `merge-tree --write-tree`) degrades to the reporter's option (a) — report only — rather than to the old silence.
- The `merge-tree rc=` in the old "could not determine" message was always `0`; it captured the exit status of `head`, not of `merge-tree`. Dropped rather than fixed — it told the reader nothing.

## [1.46.2] — 2026-07-29

Patch — `upkeep scan` reports a repo page whose clone it cannot locate instead of skipping it. Adopt with `bin/adopt.sh` or `update.sh`; no migration. Reported through the queue as `upkeep-unresolvable-clone-skips-freshness-silently`.

### Fixed
- **A page whose clone directory differs from its `sources.repo` was dropped from the freshness comparison entirely** — no warning, no row, nothing in the summary. Fail-open, and *disguised* rather than merely quiet: the same page still reaches the queue through the `verify:` path, which needs no clone, so the operator drains it and reasonably concludes the page was attended to while the freshness question was never asked. Such a page can go stale indefinitely. It also changed what a clean queue means — from *"every repo page matches its clone"* to *"every repo page whose clone I could find matches"*.
- **`sync-clones` names the clone it could not find.** Its own doctrine is that a skip is a reported outcome, applied to a dirty tree, a detached HEAD, no upstream and a diverged branch — but not to the one case where the clone is not there at all.

### Added
- **`unresolvable:` — a fifth queue kind.** It reports rather than guesses: searching the repos root for a directory whose remote matches would silently bind a page to an unrelated second checkout of the same upstream, and hard-erroring would punish a page legitimately not cloned on *this* machine, a normal state on a multi-machine vault. The row names both remedies — fix `sources.repo`, or clone it here — and drains through the same `done` verb. `scan` counts them separately, because folded into the total they read as ordinary work.

### Notes
- The scan already held exactly this principle a few dozen lines away, for a project page with an unrecognized status: *"it is exactly the page most likely to be wrong, and skipping it would recreate the invisible failure this whole queue exists to remove."* The defect was applying it to one page type and not the other — which is also why the fix reuses that vocabulary rather than inventing a parallel one.

## [1.46.1] — 2026-07-29

Patch — `submit` works in the pinned `engine/` submodule, which is the checkout it defaults to. Adopt with `bin/adopt.sh` or `update.sh`; no migration. Reported through the queue as `submit-rejects-submodule-engine-checkout`.

### Fixed
- **The guard rejected the default checkout.** `submit` tested whether `engine/.git` is a *directory*; in a submodule it is a **file** holding a `gitdir:` pointer, so the test was false for every consumer using the documented default — while the resolver's own comment states that the pinned submodule is the engine checkout every consumer already has. The test now asks the property actually required: is this a git work tree it can branch in. Fail-closed, but what it closed was the *only* sanctioned upstream channel, and the printed remedy pointed at a separate clone a consumer vault by definition does not have — so the natural next move was editing the pinned submodule in place, the time bomb the skill exists to warn against.
- **`submit` left the consumer's pinned engine parked on another commit.** It cut the proposal branch from `origin/main` and never came back, so in the submodule case the version every skill, hook and lint in that vault runs at was silently swapped, and the vault read as having an unexpected submodule pointer. The checkout is restored to where it was found; the branch survives as a ref, which is all `push` needs.
- **The proposal commit now carries the regenerated ledger.** `PROPOSALS.md` is derived from `proposals/`, so adding a queue file without regenerating left the committed ledger stale — and the drift gate then failed the **reporter's own pull request**, for a step nothing had told them to run. Intake was doing this by hand on every arrival.

### Changed
- **`push` no longer depends on the environment being re-created.** The prepared marker records the checkout the branch lives in alongside the branch name, so a submission prepared with `ENGINE_REPO` set no longer dies at push time if the variable is not still exported. This supersedes the reporter's smaller observation — that the printed `To publish:` line omitted `ENGINE_REPO` — by removing the dependency rather than documenting it. An explicit `ENGINE_REPO` still wins.

### Notes
- The pre-push preview is read from the branch, not the working tree. Reading it from disk after the restore printed an **empty box** — caught by reviewing the diff rather than by any acceptance criterion, since it lives outside the design's frame. That box is the only review of *meaning* anywhere in the chain, and a safety surface that fails silently is worse than none; CI now asserts it shows the block.
- The new check builds a real submodule fixture, because a fixture whose `.git` is a directory cannot reproduce the bug at all — it asserts that shape first, so the test cannot pass vacuously.

## [1.46.0] — 2026-07-28

Minor — the copy-paste proposal channel is retired. `submit`/`push` are the way proposals travel; `stash` still runs, warns, and is no longer taught anywhere. Adopt with `bin/adopt.sh` or `update.sh`; no migration. Completes the sequencing `engine-proposal-file-queue` asked for.

### Changed
- **`stash` is retired.** It existed because a forward-only copy-paste handoff that was not kept could not be re-sent — which happened twice, and one of those could not be recovered at all. `submit` makes the block a committed file, so that durability is now the transport's own property. A stashed block is **invisible to the engine**, which is the defect the queue removed: nothing observes a git-ignored, per-machine outbox, so *sent* and *never arrived* look identical from the consumer's chair.
- The skill and `USAGE.md` no longer teach it. `status`'s outbox reading stays, so anyone holding a legacy block is not stranded.

### Notes
- **The verb is not deleted, deliberately.** Removing a documented subcommand from a consumed component is a breaking change, and this engine reserves that for a MAJOR with a reviewed migration — `update.sh` refuses a MAJOR bump precisely so that decision is never made by accident. Retirement is about the channel no longer being taught or used; deletion can ride a v2.0.0 whenever one is warranted.
- **The sequencing condition was met before this shipped, not assumed.** `engine-proposal-file-queue` asked that copy-paste be retired only *after* the queue accepted a real end-to-end submission — not on merge. That has now happened twice: three submissions from a second vault across an account boundary, and one from this vault, all landing as pull requests with no clipboard step.
- CI asserts **both halves** of a retirement, because a deprecation nobody sees is not a deprecation: `stash` must say it is retired, and no imperative in the skill may prescribe it while `submit`/`push` must be what it actually teaches.

## [1.45.1] — 2026-07-28

Patch — the GitHub Release title is no longer cut at punctuation inside an inline code span, and the logic that derives it is now testable. Adopt with `bin/adopt.sh` or `update.sh`; no migration. Reported through the file queue as `release-title-splitter-cuts-inside-code-spans` — the first proposal submitted end-to-end through the queue itself.

### Fixed
- **A colon inside a code span ended the release title.** The derivation stripped backticks one step *before* splitting on clause punctuation, destroying the very markers that distinguish a token from a boundary — so a summary containing `` `Proposal:` `` published as *"<version> — the Proposal"*. The split is now code-span aware: punctuation inside backticks belongs to a token (a trailer name, a filename, a ratio) and ends nothing. The reporter identified the ordering as the mechanism rather than guessing at the symptom, and that read was correct.

### Changed
- **`bin/release-title.sh`** — the derivation moved out of `release.yml`. Inline, it ran **only on a version-tag push**, so no check ever exercised it, and it had been wrong twice on that account: once slicing mid-word and leaving raw markdown, once on this. A copy in a test and a copy in the workflow would drift; one script used by both cannot.

### Notes
- Nine assertions, including both directions of the fix — a colon inside a span must **not** cut, and the same colon outside one must still cut — plus a guard that **every** shipped CHANGELOG section yields a non-empty title.
- **This release closes the loop the queue was built for.** The defect was found on 2026-07-28 while shipping v1.42.1, worked around by hand-checking each title for four releases, submitted through `submit`/`push` once those verbs were fixed, merged as its own arrival record, and drained from the queue. No copy-paste at any point.

## [1.45.0] — 2026-07-28

Minor — project pages get the decay signal repo pages already had, drainable through the existing queue. Adopt with `bin/adopt.sh` or `update.sh`; no migration. Reported through the file queue as `project-page-staleness-queue`.

### Added
- **`upkeep scan` queues stale project pages.** A repo page carries `ref`/`sha` provenance and a `verified:` stamp, both feeding the queue; a project page had **neither**, so one nobody had touched in weeks rendered identically to one confirmed accurate yesterday and every gate passed on both. Status-gated: `active` on a short horizon, `paused`/`planned` on a much longer one asking *should this still be paused?*, `done` exempt outright, and an unknown or missing status reported **unassessable** rather than skipped.
- **`reviewed:` on a project page** — an explicit "I read this and it is still right". Thresholds are vault knobs (`UPKEEP_STALE_ACTIVE_DAYS` default 14, `UPKEEP_STALE_PAUSED_DAYS` default 90).

### Notes — what the intake review changed
- **The signal is derived from git, not read from `updated:` as proposed.** Measured against a real vault before deciding: **two of three active project pages disagreed with git by three days**, drifting toward *looking stale* — so a queue built on that field fires on pages that were in fact touched. This is the engine's own rule applied to the proposal: hand-maintained status drifts and a derived answer cannot. Age is now the newest of `reviewed:`, git's last-commit date, and `updated:`, and `scan` reports which one answered.
- **`reviewed:` exists because otherwise the queue could never reach zero.** Confirming a page is still accurate changes nothing, so the item re-fires on every scan — the always-red failure this engine keeps re-learning. The proposal **rejected** a `verified:`-style stamp as adding no information over `updated:`; right about information, wrong about function. Its job here is resetting the clock without fabricating a content edit.
- **The honest limit is documented rather than assumed away:** a bulk reflow or index regeneration bumps the git date with nobody having read the page. Git still beats `updated:` — it cannot be *forgotten*, only spuriously satisfied — but only `reviewed:` cannot be satisfied mechanically.
- **The threshold default was deferred until the reset mechanism existed**, since without one *any* threshold yields permanent entries.
- **Two assertions from v1.44.1 were silently unhooked, and CI caught it here.** That release reworded the citation error to *"has no proposal in proposals/ **and** no row in PROPOSALS.md"*, so two steps grepping for `"has no row in PROPOSALS.md"` stopped matching — they would have passed against a genuinely broken gate. v1.44.1 was merged on local evidence while GitHub Actions was down for several hours; the local proxy ran `lint-proposals` itself but not the step that asserts its *messages*, which is precisely the gap. Both now match the stable clause only. **Worth stating plainly: merging without CI had a real cost, and this was it.**
- **A malformed date parsed on macOS and was rejected on Linux, so a test passed locally and failed in CI.** `days_since` handed its input straight to `date(1)`: BSD `date -j -f` parses a leading date and ignores trailing garbage, GNU `date -d` does not. It now validates the shape first — a check whose answer depends on which `date(1)` is installed is not a check. (The malformed value came from a fixture using `printf %s` on a field carrying an escape; `%b` now.)
- Two CI assertions initially failed for arithmetic reasons rather than defects — after committing the fixture every page is age 0, so a `0` threshold cannot fire and the drained item is no longer queued. Corrected to assert the knob and the verb where each is actually observable.

## [1.44.1] — 2026-07-28

Patch — four defects in the v1.44.0 proposal queue, all found by **using it**: the first real consumer submission could not publish, the second carried the first's file, and merging one turned `main` red. Adopt with `bin/adopt.sh` or `update.sh`; no migration. Reported through the queue itself as `push-verb-omits-git-push` and `submit-branches-from-head-not-main`.

### Fixed
- **`push` never pushed the branch.** `do_push` called `gh pr create --head <branch>` without a preceding `git push`, so the head ref did not exist and GitHub rejected it — *"Head sha can't be blank … No commits between main and proposal/<slug>"*. `gh` pushes a current branch in some invocations but **not** when the target repo is pinned with `--repo`. Found on the verb's first real use; nothing had ever exercised the publish half, because the CI fixture deliberately has no remote. The branch is now pushed first, and a failure *after* the push says so explicitly rather than repeating "nothing was published", which would be false at that point.
- **`submit` branched from `HEAD`, not `main`.** `submit` leaves its own branch checked out, so a second proposal was cut from the first one's branch and its pull request carried **both** files. It now branches from `origin/main` (falling back to `main`) and **prints the base it used** — the reporter noticed only because the discard hint named the wrong branch, so the base is now stated rather than inferred.
- **An arrival turned `main` red.** Merging a proposal PR *is* the arrival record by design — and it necessarily makes the generated `PROPOSALS.md` stale, which `lint-proposals.sh` treated as an error. So every arrival failed the build until someone regenerated by hand: **the remembered manual step the queue was built to remove, reappearing one layer down.** The trailer gate now resolves a citation against the **queue** (the source of truth), falling back to the table for a repo without one, and ledger drift is a **note**. The table is a rendering; failing the build for its staleness punishes the merge that records arrival.

### Notes
- **Also folded in from the untagged `[Unreleased]` entry (CI only): a queue assertion was coupled to the repo's own contents and went red with no code change.** It grepped the live queue for the drain instructions, which `queue` prints only when something is open — and the commit immediately after recorded that proposal's outcome, draining the queue. Green to red on ordinary work. Re-pointed at a **fixture** queue, and widened while there: an open proposal is listed, a resolved one is hidden without `--all` and revealed with it, a drained queue says so, and drain instructions are **not** printed when there is nothing to drain. An assertion whose truth depends on ordinary repo state is not testing the code.
- **A fourth, found while draining: the soft-wrap gate rejected the incoming proposal files themselves.** They are consumer-authored payloads written in someone else's vault, so the submitter has no reason to know this repo's wrap convention — and applying it made every arrival redden `main` for a rule that should not govern incoming content. `proposals/` is now excluded from that gate. Exactly the ledger-staleness shape again: **the merge that records arrival must not be the thing that breaks the build.**
- **All three are seam defects**, the shape distilled the day before: each component behaved as written, and the failures lived in `submit`→`submit`, `push`→`gh`, and merge→lint. None was reachable by reviewing a single part.
- **The consumer-side reports were unusually good and are worth the pattern**: each reproduced at the pinned version, named the mechanism rather than the symptom, and *independently verified the tool's own claim* — `git ls-remote` confirmed the "nothing was published" abort was truthful rather than taking it at face value.
- **Self-inflicted, recorded rather than buried:** a `git reset --hard` used to drop a scratch commit also discarded all three uncommitted fixes, and a second stray `--hard` dropped a ledger commit from the branch (its content survived in the next commit; `origin/main` was unaffected). Nothing was lost, but the habit is wrong — commit or stash before resetting, and the repo has prior history with exactly this.
- **The `v1.44.1` tag was cut retroactively on 2026-08-14**, at `fdedc38` — the commit carrying these fixes, which introduced this section, and which is exactly `v1.45.0^`. It was never cut at release time: this is the **only** version in this whole file that reached `main` with a heading and no tag, and it was found by a verify pass checking every version this file cites against `git tag`, not by any gate. No content was lost — the fixes rode into `v1.45.0` hours later, and `status` resolved both proposals against that tag throughout. What was wrong is the **record**: a consumer pinned at `v1.44.0` had no `v1.44.1` to advance to, so `update.sh` stepped them over a PATCH straight to a MINOR, and `git tag --contains` credited these fixes to the release that did not make them. Because `release.yml` reads the CHANGELOG from the **tagged tree**, the published notes are July's text and do not contain this paragraph; the GitHub Release carries an August publication date for a July version, while the tag points at July's commit, which is the fact that matters.
- **Nothing gates this class, and this note is not a fix for that.** A heading with no tag is invisible to every check here: `lint-docs.sh` and `lint-proposals.sh` never read this file, and `release.yml` only ever runs *because* a tag was pushed, so the one case it cannot see is the tag that never existed. Left unbuilt deliberately rather than overlooked — one occurrence in sixty-odd releases does not yet say whether the right gate belongs in CI or in the release ritual.

## [1.44.0] — 2026-07-28

Minor — proposals become **files in a versioned queue directory**, submitted by pull request, replacing the copy-paste channel. Adopt with `bin/adopt.sh` or `update.sh`; the existing ledger migrates automatically and every recorded slug resolves identically before and after. Reported through `engine-proposal` as `engine-proposal-file-queue`.

### Added
- **`proposals/<slug>.md` — the queue, and the source of truth.** The filename is the correlation key. Frontmatter carries only what git cannot answer: `outcome:` (`open` | `accepted` | `partially-accepted` | `rejected` | `alias`), `received:`, `reason:` (required for a decline), `alias:`. **`shipped` stays derived** from `git tag --contains` on the trailer commit — the release does not exist when the trailer is written, and this engine already rejected storing it once.
- **`submit` and `push`, deliberately two verbs.** `submit` runs the fail-closed boundary scan first, prepares a branch locally, and prints the exact text that will become public; `push` performs the irreversible act and forks on demand for a consumer without write access.
- **`bin/gen-proposals-ledger.sh`** renders `PROPOSALS.md` from the queue between sentinels, and `lint-proposals.sh` gained a drift check so a hand-edit is caught at pre-commit rather than in review.
- **`bin/engine-proposal.sh queue`** — the **engine-dev work-list**: open proposals oldest-first (`--all` for resolved), with the drain procedure printed beside the list. It is the one subcommand that does not take `--vault`, because it runs in the engine repo. Added during review when the question "can an engine-dev session actually process this queue?" turned out to have the answer *no*: every verb was consumer-oriented, so draining meant `ls` plus grep — the storage format existed but the work-list the proposal asked for did not.
- **`status` distinguishes three local states** — never written, written-locally, submitted-pending — from local evidence alone.

### Changed
- **`outcome` and `shipped` are now orthogonal.** The old single-column table could say only one, so a proposal that was *partially accepted* and *shipped* had to pick. `project-summary-volatility-gate` is exactly that case and is now recorded as both.

### Notes — what the intake review changed
The transport diagnosis was right and is kept whole. Four decisions were changed before building.

- **`submit` does not push.** The proposal specified scan → branch → commit → open PR as one verb. But the repo is **public** (verified, not assumed), and the scan matches only *derived* identifiers — it cannot see **semantic** leakage, where a private workflow is described in generic-sounding prose. Copy-paste was doing unglamorous safety work: a human necessarily read the text at the moment of publication. Automating end-to-end would have deleted the only review of *meaning* while claiming to improve safety. Splitting the verbs keeps that review without restoring the clipboard.
- **Acceptance criterion 4 had no mechanism.** "Written locally" vs "submitted" cannot be distinguished by a tool that is offline by design — `status` resolves against `origin/main` only when something already fetched it, and an open-but-unmerged PR is in neither the pin nor `origin/main`. Now derived from local markers written at prepare and push time, with the per-machine limitation stated in the output rather than left to imply "nothing outstanding".
- **The banner return path was dropped as specified.** `session-boot.sh` and `session-preflight.sh` make **zero** network calls, so a nudge would report stale outcomes indefinitely on a machine that never runs `update.sh` — observed live the same day, where a shipped proposal read `unknown` until an explicit fetch. Outcomes arrive at **pin-bump time** instead: honest, offline, and already a moment the operator is paying attention. A return channel that silently lags is this project's own failure mode relocated one layer down.
- **`PROPOSALS.md` is generated, not retired.** Retiring it in this change would also rewrite the `Proposal:` trailer contract, `lint-proposals.sh` (which hard-errors on a trailer with no row), and the CI job — including the literal-citation reading shipped hours earlier in v1.42.1. The objection to keeping it was *two sources that can disagree*; a generated file cannot disagree with what generated it. Retiring it is a separate, safe change once nothing reads it.

### Fixed in the same change — two contradictions the rewrite introduced
- **The skill told the engine dev to hand-edit a file this PR made generated.** §6 still said "append a row to `PROPOSALS.md`", which would now trip the drift check added here — the documented intake step would have failed the gate shipped alongside it. Intake now records the outcome in the proposal's own frontmatter and regenerates.
- **`stash` was still described as "required, not optional".** True when copy-paste was the only channel: a forward-only handoff that was not kept could not be re-sent. `submit` makes the block a committed file, so the durability the stash provided is now the transport's own property. Demoted to the fallback for a vault that cannot reach the engine repo.

### Notes — build
- **`received:` for migrated rows is the date the row entered the ledger, not necessarily the arrival date**, and the files say so. For three rows the release demonstrably predates it; the true date was never recorded, so it is stated rather than back-filled with a guess.
- **The generator emptied `PROPOSALS.md` on its first run** — `awk -v` cannot carry a multi-line string, and the failure was silent enough that `mv` installed the empty result. It now splices from a file and **refuses to write an empty ledger**, because a generator that empties its target has failed regardless of what awk's exit status said.
- **A CI assertion was testing the fixture's limits, not the code**: it required a *derived* release to resolve inside a fixture engine that has no `Proposal:` trailers in history. Re-pointed at a back-filled row, which resolves without trailers. Same family as the v1.43.0 fixture note.
- The step's `sed -i` was GNU-only. Made portable so the step can still be extracted and run on a workstation, which is how several real defects surfaced this week.

## [1.43.0] — 2026-07-28

Minor — a project page's one-line index hook must now name **identity** rather than current state, enforced by a deterministic gate through a content-hashed ratchet. Adopt with `bin/adopt.sh` or `update.sh`; adoption seeds a baseline so an existing vault goes green rather than red. Reported through `engine-proposal` as `project-summary-volatility-gate`.

*(First clause deliberately avoids an inline `summary:` token — `release.yml` cuts the release title at the first `.`, `;` or `:` followed by whitespace, so a colon inside a code span truncates it. Queued as `release-title-splitter-cuts-inside-code-spans`; this is the workaround until that ships.)*

### Added
- **`SCHEMA.md`: `summary:` names identity, not state.** The Projects buckets are generated from `status:`/`summary:`, so `summary:` is the machine-read surface of a project page — yet it lives in frontmatter, away from the `Current state` section SCHEMA already marks "overwritten each session". Authors fill it with current standing ("built, not deployed", "still on v1.2"), which goes **false through the passage of time with no edit to the page at all**; the generated index then advertises a state the page's own body contradicts, and every existing gate passes because every existing gate is structurally sound. It is also duplication — the index already renders standing as the bucket heading. **This is the part that retires the class:** a summary naming no decaying fact cannot decay.
- **`bin/lint-summary-volatility.sh`**, wired as `lint.sh` section 8. Marker list (versions, dates, fractions, state verbs), **status-gated**: a `done` project's claim is frozen and warning about it is pure false positive, while the same claim on active/paused/planned decays.
- **`adopt.d/60-seed-summary-baseline.sh`** — seeds the ratchet once, so a vault adopts green. Strictly add-only: if a baseline exists the step does nothing, because re-seeding would silently re-grandfather violations introduced *after* adoption, turning the ratchet into a rubber stamp.
- **`scaffold/summary-volatility-markers.txt`** plus two `.wiki-gates.conf` keys — `summary_volatility_markers` (override the list) and `summary_baseline` (relocate the ratchet).

### Changed
- **`SCHEMA.md` settles the `status:` enum at `planned|active|paused|done`.** It documented three values while `gen-projects-index.sh` has always rendered a fourth `planned` bucket. A gate keyed on "not `done`" would have inherited that ambiguity.

### Notes — what the intake review changed
The proposal arrived well-formed and its diagnosis was right; three of its specified decisions were still overturned before anything was built.

- **Enforced, not warn-by-default — the proposal's central mechanism, inverted.** It specified warning so existing vaults would not fail lint on adoption. But `lint.sh` is the pre-commit gate *and* CI, so a warn on pre-existing offenders prints on **every commit forever** — the standing-noise failure this engine has now fixed repeatedly, and a direct contradiction of holding gates at zero. The **ratchet** dissolves the trade-off the proposal was navigating: grandfather today's offenders, error on anything new. Its acceptance criterion "exits 0 on a vault with pre-existing offenders *without the strict flag*" was therefore rewritten, not satisfied — the criterion encoded the decision being overturned.
- **The baseline keys on `sha256(summary)`, not the page slug.** The proposal proposed a slug allowlist on the precedent of the external-refs file — but that allowlists *link targets*, which are stable. A slug-keyed exemption outlives the text it excused: rewrite the summary into something genuinely decaying and the page stays exempt forever. Hashing makes the ratchet one-way, and CI asserts both halves (a rewritten summary loses its exemption; an untouched one keeps it).
- **The bare marker `live` was dropped, because the reported precision did not reproduce.** The proposal measured "26 project pages, 5 status-gated hits, all 5 genuine". The vault available here has **23** pages and yields **2**, and *both are false positives* — `live` used adjectivally ("a **live** artifact IS the work queue", "first **live** candidate"). Different sample or different regex; either way the precision claim was re-derived locally rather than inherited, and `live` now requires a state phrase. The marker list also became **data** with a per-vault override, since which words are volatile is a property of how a vault writes, not of the engine.
- **An unknown or missing `status:` flags rather than skips** — fail closed, so `status: activo` cannot buy a silent exemption. Not raised in the proposal.
- **The gate says what it is not.** It detects volatile *vocabulary*, not staleness; recall is unbounded ("awaiting the lender's callback" decays as hard and matches nothing). Both SCHEMA and the gate's own success output state that a clean run means "no listed marker", never "these summaries are stable" — a green proxy must not read as a proof.
- **The pre-push diff review caught one thing the design pass could not.** `--seed-baseline` on an already-clean vault wrote a baseline containing zero entries, while the adoption step carried its own separate cleanliness test to avoid exactly that. Two places deciding one thing is how they drift — and worse, the empty file would make a later seed look already-run to the add-only adoption step. The decision now lives once, in the tool: nothing to grandfather, no file written.
- **Kept from the proposal as correct:** the identity/state split itself, the status gate (it cut the candidate set 13 → 2 on the measured vault), and the rejection of an LLM-judged consistency check on the grounds that the lint layer is deliberately deterministic and offline — CI asserts this gate runs with network tools disabled and references no model.

## [1.42.1] — 2026-07-28

Patch — the `Proposal:` citation convention required a placement that the project's own workflow made impossible, so following the instructions produced a state CI rejected. Placement is no longer required. Adopt with `bin/adopt.sh` or `update.sh`; no migration. Closes [#60](https://github.com/pleejr/wiki-engine/issues/60).

### Fixed
- **A citation is now read wherever it appears, instead of only in the final paragraph.** The convention was `Proposal: <slug>` in the commit's last block, so git's trailer parser would see it — and for a squashed merge, that meant the **pull request description's** final paragraph. But GitHub appends its own `---------` + `Co-authored-by:` footer to the squash body, which then *becomes* the last block. The slug the author put last stops being last, `%(trailers:key=Proposal)` returns nothing, and `lint-proposals.sh` hard-fails.
  - **The instruction and the check disagreed, and GitHub decided the outcome.** This is not an edge case: it fires on every PR whose body ends as the skill instructs. v1.42.0 hit it, and `main` went red on merge.
  - **Detected at the worst possible moment.** The failure is only visible *after* the squash, when the sole remedy is amending the tip of a published branch and force-pushing. v1.42.0 required exactly that.
  - **Placement was never what the slug is for.** It is a correlation key; git-parseability bought nothing except compatibility with `%(trailers)` — an implementation detail of the two scripts this repo owns. `bin/lint-proposals.sh` and `bin/engine-proposal.sh status` now both read the literal line, and are kept in step deliberately: if only one had changed, a shipped proposal would read as `unknown` to the reporter.
  - The old placement error has nothing left to protect — an unparsed line is no longer read as untagged — so it is now a **note**, not a failure. It still tells you `git log --format='%(trailers:key=Proposal)'` will not show what lint found.
- **Quoted examples are skipped rather than rejected.** Under the old count-mismatch scheme, a commit quoting the convention at column 0 tripped a loud error, fixable by indenting. Reading literally would instead have *silently credited* the quote as a real citation, so quote-handling had to move from "error out" to "don't look there": lines inside a ``` fence are ignored by both scripts. CI asserts both directions — a fenced slug with no ledger row must not fail lint, and **the same slug unfenced must still fail**, so the skip cannot quietly widen into swallowing real citations.

### Notes
- **The regression test carries its own fixture guard.** It asserts that git genuinely *cannot* parse the constructed footer shape before asserting that lint can — otherwise a fixture that accidentally kept the trailer parseable would pass while proving nothing. Same class as the v1.42.0 fixture that created the capture file fresh and erased the condition under test.
- Two earlier rows shipped `derived` before this surfaced, so the convention had been holding on the shape of those particular PR bodies rather than on anything guaranteed.

## [1.42.0] — 2026-07-28

Minor — the SessionEnd capture hook and the concurrency guard were each correct and jointly deadlocked the vault's most-travelled path: every session ended by dirtying canonical, and the next session's `integrate` refused. Fixed at both the cause and the over-breadth. Adopt with `bin/adopt.sh` or `update.sh`; existing vaults need the one-line migration under **Migration**.

### Fixed
- **`rag-capture.sh`'s buffer no longer dirties canonical, because it is no longer tracked.** The hook runs at SessionEnd and appends to `raw/sessions/YYYY-MM.md` in the **canonical** checkout — necessarily, since by SessionEnd the session's worktree has already been `gc`'d, so there is nowhere else to write. That file was tracked, so **every session that ended left canonical dirty**, and the next session's `integrate` hit the categorical `status --porcelain -uno` check and refused — while `guard` refused the commit that would clear it. Two correct guards, jointly a deadlock.
  - **Untracking is right on content grounds, independent of the deadlock**, which is why it was preferred over having the hook commit itself. The blocks hold this machine's **absolute transcript paths** and local repo HEADs — meaningless on another machine, and a mild boundary smell in a synced repo. `SCHEMA.md` already called the buffer disposable per-machine scratch; tracking it contradicted that.
  - Both consumers already read it from `$WIKI_PATH` (canonical), not from a worktree — `checkpoint` §2/§3 and `wiki-context`'s review-and-promote step — so nothing needed it in git. `raw/sessions/.gitkeep` stays tracked, so the node folder still ships.
  - Propagates to existing vaults through the add-only `adopt.d/40-vault-gitignore.sh` reconciler; no new adoption step.
- **`integrate`'s canonical dirty-check is now path-precise instead of categorical.** It refused on *any* tracked modification anywhere in canonical, which is strictly broader than the danger: a fast-forward can only clobber an uncommitted edit to a path it actually **changes**. The check now runs after the rebase — the first point where `main..branch` is exact — and refuses only on the intersection, **naming the offending files** instead of git's generic message.
  - **Narrower is not less safe here**: `git merge --ff-only` refuses to overwrite a locally-modified file on its own, and still runs immediately after. Git keeps the veto; this check exists to fail earlier and more legibly.
  - **This is the half that rescues already-tracked buffers.** Gitignore does not untrack an existing file, so every vault that adopts this still has a tracked buffer until it runs the migration — and path-precision is what keeps those vaults working in the meantime.
  - Same failure the `-uno` flag was introduced to fix for **untracked** files, one notch deeper: a check that is always red is a check that gets bypassed. The engine's own hook was what guaranteed the tracked half would be red too.

### Migration
Existing vaults carry the buffer as a tracked file. One line, from the vault root, retires it without deleting anything on disk:

```sh
git rm --cached --quiet raw/sessions/*.md && git commit -m "untrack the per-machine capture buffer"
```

Deliberately **not** automated: `adopt.d/` steps are add-only and must never remove or rewrite what a vault tracks. Skipping it is safe — path-precise `integrate` handles a tracked buffer — it just leaves canonical permanently dirty in `git status`.

### Notes
- **Found by running `checkpoint`, not by inspection** — the second consecutive release whose defect surfaced that way (see v1.41.0). The ritual is the only thing that exercises `ensure` → `integrate` → `gc` against a vault that has actually had sessions end on it.
- **The narrowing is a deliberate contract change, and CI asserted the old one.** The concurrency-model step required `integrate` to refuse a tracked modification in canonical — with a fixture whose dirty path (`notes/seed.md`) was *not* one the fast-forward touched, so it was asserting the over-breadth itself. Updated to the precise contract, and split so the assertion cannot be weakened by accident: non-overlapping dirt must proceed **and leave the edit intact**; overlapping dirt must still refuse **and still not clobber**.
- **My own new test aborted under `bash -e` and would have silently skipped its last checks.** CI runs steps with `-e`, where `out="$(cmd)"; rc=$?` aborts on the expected non-zero before the status can be read; verifying locally under a plain `bash` hid it, because the harness was *more permissive* than production. The existing step already carried a comment warning about exactly this. Fixed to `|| rc=$?` and re-verified under `-e`. Third distinct instance this release of a check that could not fail.
- **The first regression fixture was wrong in the way the engine keeps rediscovering.** It let the hook create the monthly file fresh — which is **untracked**, invisible to `-uno` — so the deadlock could not reproduce and the test passed against the bug. Split into two fixtures: a fresh vault (buffer must be untracked *and* ignored) and a legacy vault with the buffer pre-committed (the reported case). Another instance for the consumer-side `tests-inherit-the-design-blind-spot` note.
- **One claim in the incoming report was rejected on reproduction.** It flagged that the refusal "leaves the index staged" as a secondary defect of `guard`. It is not: the caller's own `git add` staged the file, and every failed pre-commit hook leaves the index as the caller left it. `guard` mutates nothing.
- The report also said there was **no sanctioned exit**. Overstated — `git stash` was always available and the refusal message named it. The real defect was the over-breadth, not the absence of an escape.
- Reported through `engine-proposal` from the consumer side of this machine's own vault.

## [1.41.0] — 2026-07-27

Patch-shaped — `gc` could never reap a `wt/*` branch whose worktree was already gone, because a branch was only ever evaluated as a *side effect* of retiring its worktree. Third route to the same unbounded accumulation. Adopt with `bin/adopt.sh` or `update.sh`.

### Fixed
- **An orphan `wt/*` branch was unreapable by any invocation.** Branch deletion lived inside `retire_worktree`, so it ran only when a worktree was being retired; the bare `gc` sweep looks for stale *worktrees* and therefore never reached a branch whose worktree had already been removed — by a crashed session, or by `git worktree remove` called directly. Such a branch accumulated forever, which is the same growth v1.28.2 and v1.38.0 were each cut to stop, arrived at by a third route.
  - **Found in the wild, not by inspection**: retiring this session's own worktree left one behind that was provably contained by **both** the ancestry and the v1.38.0 content test, held zero commits ahead of `main`, and still had to be deleted by hand.
  - The containment logic is now `retire_branch`, called by **both** paths — so the worktree route and the sweep can no longer disagree about what "contained" means, and a future change to one is a change to both.
  - **A branch checked out anywhere is excluded by decision, not by accident.** It belongs to a live session (or to canonical). `git branch -D` would refuse regardless, but relying on that would make the skip incidental; CI asserts the *assessed* count excludes it rather than only checking the outcome.
  - Fail-safe direction unchanged throughout: an orphan holding real work is kept, named as `UNINTEGRATED CONTENT`, and asserted still readable afterwards.

### Notes
- Found while running `checkpoint` — the ritual exercised `ensure` → `integrate` → `gc` and surfaced a gap that no test covered because no test had ever left a branch without its worktree.

## [1.40.0] — 2026-07-27

Minor — a new **`upkeep sync-clones`** verb: a guarded, fast-forward-only clone refresh, so a drain reflects true upstream instead of whatever the local clones happen to be at. The detector stays offline. Adopt with `bin/adopt.sh` or `update.sh`.

### Added
- **`bin/upkeep.sh sync-clones [--check]`.** `upkeep scan` and `verify-status` measure freshness against the **local clone's HEAD** — offline and deterministic by design, and that design is right. But it means a drain is only as current as the clones on that machine: when a clone lags, the drain refreshes the page and stamps `verified:` against a sha behind the real release.
  - **The asymmetry is what makes this worth engine support rather than a documented habit.** A lagging clone produces a **false negative** — the page looks verified and current, so nothing flags it. The failure is invisible in exactly the output that exists to surface staleness, and the cost is a second full drain once someone notices, because the first has written a misleading signal the second must overwrite.
  - **Conservative by construction: every state is decided before anything is touched.** Only a proven fast-forward is applied — `git merge --ff-only` runs solely after `merge-base --is-ancestor` has already established the case. No force, no stash, no rebase. **`git pull` is deliberately not used**: it consults `pull.rebase` and friends, so what it actually did would depend on the operator's config rather than on this code. CI asserts the absence of all four **at the command level**, by reading the verb's own source, not merely by observing outcomes.
  - **A skip is a reported outcome, not an error.** A dirty tree, a detached HEAD, a branch tracking no upstream, a diverged branch, and a failed fetch are each named in the output. Silence about a clone the tool refuses to touch would recreate the original bug one level up, with the operator again believing everything was current.
  - **The vault's own checkout is never pulled** — a point the proposal did not raise. A vault that documents itself has one page whose clone *is* the tree a session is working in, possibly with a live worktree holding uncommitted work; pulling it from underneath is the exact hazard the concurrency model exists to prevent, and no freshness benefit could justify it. Matched by physical path, as `scan`'s self-page suppression already does.
  - **It stays a separate, deliberate step, and the detector stays offline.** Folding a fetch into a "just tell me what is stale" command would trade away the determinism that lets `scan` run anywhere — including with no network, and on intentionally pinned clones — and would add latency and failure modes to a read-only-sounding verb. CI proves it by running `scan` and `verify-status` under a `git` that dies on any network verb.

### Notes
- **`--check` is deliberately hedged.** It reports what it *would attempt*, not what would happen: divergence is only knowable after a fetch, so promising the fast-forward would be a claim `--check` cannot make without doing the thing it exists to avoid.
- **This block was a reconstruction, and was weighted as one.** The original was handed off ~2026-07-24 before `stash` was mandatory; no copy survived, and it was rebuilt from a consumer lesson note covering the same ground. The reporter flagged that explicitly rather than passing it off as the original. The underlying gap — `stash` being optional — was closed in v1.34.0, so this failure mode does not recur.
- Second consecutive proposal whose original never arrived; both were re-sent only because v1.34.0's `status` could distinguish "unknown" from "queued". This one closes the six-block backlog that discovery produced.
- Reported upstream from a consumer vault through `engine-proposal`.

## [1.39.0] — 2026-07-27

Minor — `upkeep`'s tag-aware detector compared a page's recorded `ref` against the clone's **clean** tag, while ingest commonly recorded the full `git describe` form. Those can never be equal, so every such page was flagged stale forever and the one genuinely-stale page was buried among them. Adopt with `bin/adopt.sh` or `update.sh`.

### Fixed
- **A `git describe` ref false-flagged a repo page for refresh, permanently.** SCHEMA's convention is `ref: <latest release tag>` and nothing enforced it, so pages commonly carried `vX.Y.Z-<N>-g<sha>`. `upkeep scan` compares against `git describe --tags --abbrev=0`, which the describe form never equals — reported by a consumer as **29 false refresh items out of 30**, with exactly one genuine drift. A queue whose real item is one line in thirty is not a queue anyone drains: the same "a signal that always fires stops being read" failure as the always-kept `gc` branch (v1.38.0) and the always-red `integrate` check.
  - The detector now normalises a recorded ref to its base tag before comparing. **Nothing is lost by normalising**: the commit offset and sha the suffix encodes are already carried by `sources.sha`, and the two staleness axes stay independent — `refresh` compares provenance to the clone, `verify` compares `verified.against` to `sources.sha`.

### Added
- **`lint.sh` — `repo ref is a clean tag`.** Prevents ingest from reintroducing the form. **Deliberately a negative check**: asserting a ref *is* a clean tag is not something lint can do, because tags are arbitrary strings (`stable`, `release-2024-01`) and the only real test is "does this tag exist in the clone?" — which would make a write-time gate depend on every documented repo being cloned at a particular path on whatever machine is committing. A gate that cannot run everywhere gets loosened until it cannot fail. Rejecting the describe *form* needs no clone and cannot false-positive on a legitimate tag.
- **`adopt.d/50-normalize-repo-refs.sh`, and it ships WITH the gate rather than after it.** The engine's gates are held **at zero**; shipping enforcement alone would have violated that on arrival, handing every affected vault a backlog it did not create, could not commit past, and had no tool to clear. The incoming proposal sequenced tolerance first and enforcement second for this reason — but sequencing does not fix it, because the tolerance makes the refs harmless, which is exactly why nobody would ever rewrite them. Narrow (only a trailing `-<N>-g<hex>`, only on a `ref:` line in `repos/`), reversible, idempotent, and `sha:` is untouched. Precedented, not novel: `update.sh` already rewrites the engine page's provenance and leaves it for review; adoption never commits into a consumer's vault.

### Changed
- **`wiki-repo` and `SCHEMA.md` now say which command to use** — `git describe --tags --abbrev=0`, not `git describe --tags` — and why, so the convention is stated where it is acted on rather than only where it is defined.

### Notes
- **This proposal was originally handed off ~2026-07-24 and never arrived.** The consumer recorded it as "handed off, engine-dev owns it" and waited three days on nothing. It was re-sent after v1.34.0's `engine-proposal.sh status` reported the slug as **`unknown` — no row in the engine ledger**, which under that convention means the engine has no record of receiving it. First real use of the round-trip, and the first case where "handed off" and "never arrived" were separable at all — the exact ambiguity `proposal-slug-roundtrip` was built to remove. Its arrival row here was written before any code was.
- The reporter's 29:1 measurement does **not** reproduce on the reference vault, whose four repo pages carry clean refs — the defect is real by mechanism and confirmed on a fixture, but the ratio is a property of how a given vault's pages were ingested.
- CI pins that the fix is not merely a mute button: a page genuinely behind the latest tag is asserted **still flagged**, before and after migration.
- Reported upstream from a consumer vault through `engine-proposal`.

## [1.38.0] — 2026-07-27

Minor — `gc` judged branch containment by **ancestry**, which is only equivalent to "merged" for the fast-forward `integrate` performs. A vault whose workflow is branch → PR → **squash-merge** therefore accumulated `wt/*` branches forever, and the "delete by hand" line fired on every session until it stopped being read. Adopt with `bin/adopt.sh` or `update.sh`.

### Fixed
- **`gc` never reaped a squash-merged session branch.** `merge-base --is-ancestor <branch> <main>` asks the right question only if the branch reached `main` by fast-forward. A squash-merge lands the work as a **new commit with a different sha**, so the branch tip is not an ancestor, and `gc` kept it — reported across **seven** consecutive worktree cycles in one session, each needing a manual diff-and-delete. Exactly the unbounded accumulation v1.28.2 was cut to stop.
  - **When ancestry says no, `gc` now asks a content question**: does merging this branch into `main` *change* `main`? If the merge result tree **is** `main`'s own tree, the branch contributes nothing and is contained however it got there. `git merge-tree --write-tree`, no working tree touched.
  - **v1.28.2 made the question right; this makes it the right question.** That release fixed containment being judged against the *upstream* rather than local `main`. This is the adjacent case: containment judged by *ancestry* rather than by content.
- **The genuinely stranded branch was worded identically to the noise.** On the same run, `gc` also surfaced a real unintegrated branch holding a session's stranded checkpoint — a correct and valuable keep, indistinguishable in the output from dozens of false ones. Keeps are now three distinct reports: `deleted … (already contained)`, `deleted … (content already in main — squash-merged or equivalent)`, `kept … — UNINTEGRATED CONTENT (N file(s) not in main)`, and `kept … — could not determine containment`.

### Notes
- **The fail-safe asymmetry is preserved, deliberately and by construction.** Deleting an unmerged branch costs work; keeping a merged one costs a stale ref. Only an *exact* match against `main`'s own tree deletes, so anything the branch still adds keeps it. A conflicting merge still writes a tree, which differs from `main`'s and so reports as unintegrated — correct, since a branch that conflicts does hold content `main` lacks. A git older than 2.38 writes no tree and reports "could not determine". **Every uncertain path keeps.**
- **Letting the vault declare its integration style through the config seam was rejected.** Inferring by content is strictly better: it needs no configuration, cannot be set wrong, and is correct for a vault that uses both styles — which is the normal case, since `integrate` fast-forwards locally while the same vault's pull requests squash.
- **CI pins all four arms, including the two that must not change.** The fast-forward path is asserted still reaped *and* the fixture asserts `integrate` actually fast-forwarded first — without that, the test proves nothing, which is how the first version of it passed while `integrate` had silently no-opped. The stranded branch is asserted both kept *and* still readable, and the old-git path is asserted to keep rather than guess.
- Reported upstream from a consumer vault through `engine-proposal` as a defect report, strengthened by the reporter from "observed once" to a counted seven-cycle recurrence before sending — which is what moved it from an anecdote to a per-session tax.

## [1.37.0] — 2026-07-27

Minor — adoption never reconciled an existing vault's `.gitignore`, and the template omitted three artifacts the engine itself creates. A vault got **dirtier the more of the engine it adopted**, and one missing entry carried a safety property outright. Adopt with `bin/adopt.sh` or `update.sh`.

### Fixed
- **`scaffold/gitignore.tmpl` was scaffold-only — nothing ever revisited it.** It is applied once, by `new-wiki.sh`; `adopt.d/` had steps for the boot hook, the skill links and the git hooks, but none for `.gitignore`. So every entry added to the template after a vault was scaffolded never reached that vault, and the artifact the entry exists to hide stayed untracked forever.
- **The template omitted three paths the engine creates**, so a **freshly scaffolded and adopted vault started dirty** — reproduced: `?? .engine-adopted` and `?? .githooks/` on a brand-new vault.
  - **`.engine-adopted`** — `apply-adopt.sh`'s own header has always described this file as "per-machine, **gitignored**". The engine asserted a property that nothing provided: the belief was written down, only the mechanism was missing. Committing it publishes one machine's adoption state to every other machine, where the fast path would then read a marker describing a different checkout.
  - **`.githooks/`** — now ignored, **and the template states why**, because this is a genuine decision rather than an oversight and leaving it unstated meant each vault resolved it by accident. Installation stays per-machine and add-only; a vault that tracked its hook would keep whatever template it first adopted, forever, with no upgrade path. Gate *correctness* does not depend on it either way — that is exactly what v1.35.0's absolute `core.hooksPath` bought.
  - **`.worktrees/`** — was hidden only via `.git/info/exclude`, which is per-checkout and **never cloned**, and only written on first use of a worktree verb. So a second machine's clone showed it untracked until that machine happened to run one. The exclude write is kept as a belt for vaults that have not yet reconciled.

### Added
- **`adopt.d/40-vault-gitignore.sh` — add-only `.gitignore` reconciliation.** Appends the entries a vault is missing, **carrying each entry's explanatory comment across** (the reason an entry exists is the part a reader needs — `.wiki-gates.local`'s comment *is* its safety rationale). Never reorders, never removes, never rewrites an entry the vault added itself: a `.gitignore` is the vault's file and adoption may only append. Matching is on **normalized** entry text, so a vault already ignoring `.upkeep` is not handed a `.upkeep/` next to it.
- **`adopt.sh` now says that node folders must be committed.** They are the one thing adoption creates that is *vault content* — everything else it writes is per-machine and ignored — so their `.gitkeep` files otherwise sit untracked indefinitely. It also names the specific trap, because `git commit -am` does not stage them.

### Notes
- **Why this is not cosmetic, in the engine's own terms.** A check that is always red is one that gets bypassed — stated here when fixing the always-dirty `integrate` and the always-passing adoption guard. A `git status` that permanently lists engine artifacts is that same failure at the human layer: it trains the operator to skim untracked paths. **That is not hypothetical, and it happened while this was being built** — standing noise from adopt-created `.gitkeep` files hid three uncommitted pages that `git commit -am` had silently not staged, in a vault whose index already referenced them.
- **One entry is a safety property, not tidiness.** `.wiki-gates.local` names the *other* boundary's identifiers; a vault that adopts the foreign-boundary gate without receiving that ignore line is one `git add -A` away from committing precisely what the gate exists to keep out. That property was carried entirely by a file the vault never received.
- **The `.githooks/` question was the shared hinge with v1.35.0, and it was settled there**: tracking it is not a repair the engine can perform, since adoption never commits into a consumer vault, so it would have fixed newly scaffolded vaults while leaving every existing one broken. Both releases fall out of that one decision rather than resolving it twice.
- The end-to-end assertion is the one that would have caught the whole class: **a freshly scaffolded and adopted vault must have a clean `git status`.**
- Reported upstream from a consumer vault through `engine-proposal` as a defect report.

## [1.36.0] — 2026-07-27

Minor — the engine named a **specific boundary value** in four places, including a copy-me frontmatter template and one line of executable code, contradicting `SCHEMA.md`'s own boundary-agnosticism rule. A page mis-stamped as a result passed every gate and then vanished from semantic recall with no message. Adds the gate that was missing and a check so the class cannot return. Adopt with `bin/adopt.sh` or `update.sh`.

### Fixed
- **Four sites named a boundary the engine cannot know.** `SCHEMA.md` states that each consuming wiki declares its own boundary and the engine is boundary-agnostic; `skills/checkpoint` and `skills/wiki-repo` asserted a literal in their Rules, `wiki-repo` also put one **inside the frontmatter template it tells the model to write into every new repo page**, and `skills/crossover` described the behaviour in prose. All four now defer to the vault's declaration.
  - **The template was the dangerous one.** The prose is something a reader can weigh against the vault's own `CLAUDE.md`; a copy-me block reads as "reproduce this verbatim". Whether a vault got correctly-stamped pages rested on the model noticing that the skill and the vault disagreed, and choosing the vault every time — a judgement call standing in for a guarantee.
- **`bin/crossover.sh` rewrote every imported page to a hardcoded literal** — `sed … /\1personal/`. Found by the systematic sweep the report asked for rather than in the report itself, and materially worse than the three known sites, because it is *executable code*: importing into a vault on any other boundary stamped every page with a value that vault does not use. Now asks the destination (`vault-boundary.sh`) and rewrites to **its** declared value; a destination with no parseable declaration has the tag **left alone** rather than guessed at, since fabricating one is precisely how the original did its damage.

### Added
- **`bin/lint.sh` — the boundary-MATCH gate, and it is the more valuable half.** The existing gate asked whether a page carries a `boundary:` field; nothing ever asked whether it is *right*. The consequence chain was silent at every step: a mis-stamped page passes boundary-present, passes the foreign-boundary gate (which reads EREs, not this field), gets committed and indexed — and is then dropped from recall by `rag-build`'s cross-boundary skip, which is correct behaviour there. The page simply stops answering and nothing says why. A write-time error turns an invisible failure into an obvious one, and covers mis-stamps from **any** source, not just the templates. Reports `not armed` when the vault declares nothing, rather than passing silently.
- **`bin/vault-boundary.sh`** — the one place that answers "what boundary does this vault declare?", so the rule is not re-implemented three subtly different ways. **Accepts any well-formed token, deliberately not a fixed pair**: matching against a hardcoded `(personal, work)` is exactly what made `rag-build`'s filter fail *open* on a vault using a third value.
- **`bin/lint-docs.sh` — a mechanical check that no shipped skill or tool stamps a boundary literal.** This defect was found by reading one line; nothing could have caught it, so the search had never been done systematically. Deliberately narrow — it matches the *stamping* form only, so the scaffolder's `--boundary personal|work` enum, prose enumerating the choice, the `{{BOUNDARY}}` placeholder and the handoff block's own `generic` marker all keep passing. A broader rule would flag every one of those or be loosened until it could never fail, which is the same defect class facing the other way.

### Changed
- **`rag-build.sh` reports the cross-boundary filter always, including zero.** The skip is right; its silence is what hid this. Three states have to be distinguishable and only one of them used to print: a steady nonzero is normal for a vault legitimately holding foreign pages, a newly nonzero one on a vault that should hold none is the signal, and **"not armed" must never look like "armed and clean"**.

### Notes
- **Reported as latent, not observed, and that is the reason to fix it.** On the reference vault all content-node pages carried the vault's declared value. The mechanism preventing the failure was a model resolving a contradiction correctly on every single page, and the failure it prevents reports nothing when it occurs — a guard that works by luck reads identically to one that works by design.
- **Load-bearing proven by reinstatement**, as with the previous two releases: the literal is put back at each of the three sites that carried it and `lint-docs.sh` must go red for each. The boundary-match gate is asserted in both directions on a vault whose declared boundary is **not** the value the templates used to name — the case that would actually have broken.
- The reporter noted the awkward interaction with v1.34.0: `PROPOSALS.md` documents that a proposal slug must never be namespaced by consumer, for the same boundary-agnosticism reason these lines violated. Stating a rule in one place while contradicting it in another is what made the sweep worth doing rather than patching the three known sites.
- Reported upstream from a consumer vault through `engine-proposal` as a defect report.

## [1.35.0] — 2026-07-27

Patch-shaped but minor by impact — the vault's write-time gate was **inert in every linked worktree**, which is the only place the workflow permits commits. Third instance of the same class; this release fixes the instance and adds the test that would have caught all three. Adopt with `bin/adopt.sh` or `update.sh`.

### Fixed
- **`core.hooksPath` was relative, so the gate ran nowhere commits are actually made.** `adopt.d/30-vault-git-hooks.sh` wrote `core.hooksPath=.githooks`. Git resolves a relative hooks path against the working tree of the checkout making the commit, so inside a linked worktree it means `<worktree>/.githooks` — which does not exist, because `.githooks/` is created by adoption and **never committed** (the engine does not commit into a consumer's vault), so it lives only in the canonical checkout. Git reports a missing hooks directory as "no hooks" and commits without a word.
  - **The gate was present exactly where commits are FORBIDDEN and absent exactly where they are REQUIRED.** In the canonical checkout the hook was found and the concurrency guard correctly refused; in a worktree no hook was found, so neither the guard nor `lint.sh` ran. Every vault invariant — link integrity, the foreign-boundary gate — was skipped on precisely the commits the workflow tells you to make. Reproduced at v1.34.0 in both directions on a scaffolded vault.
  - **Fixed by writing an absolute path**, which resolves identically from every checkout. Machine-specificity costs nothing here: `core.hooksPath` is per-checkout local config that adoption re-derives on every machine anyway.
  - **Tracking `.githooks/` instead was rejected, and not on taste.** The engine cannot commit into a consumer's vault — adoption is deliberately a human gate — so tracking would fix newly scaffolded vaults while leaving every existing one broken forever. It is not a repair the engine is able to perform.
  - **Upgrade path, because the old value is set rather than absent.** Adoption previously wrote `core.hooksPath` only when *unset*; on an already-adopted vault it is set, to exactly the wrong value, so a naive fix would have repaired nothing. The step now rewrites the literal `.githooks` — provably the value this step itself used to write — and a stale absolute path that no longer resolves (the vault was moved or re-cloned, which disarms an absolute path the same way). A `hooksPath` aimed anywhere else is still never stolen.

### Added
- **`gate_wiring_status` in `bin/adopt-lib.sh` — assert EXECUTION, not installation.** Installing a hook and pointing config at it are two claims; whether a commit is actually gated is a third, and it is the only one that matters. All three instances of this bug passed the first two while failing the third, and every reporting surface said "adopted". The helper resolves `core.hooksPath` the way git does, **per checkout** — asking each worktree separately, since that is where relative and absolute diverge — and reports `gate ARMED` / `gate INERT` per line. Adoption runs it after wiring and warns loudly if any checkout would commit ungated.

### Notes
- **The existing regression test could not see this, and its fixture is why — for the second time.** The v1.28.1 test's first version passed with the bug reinstated because the fixture created `engine/` as *tracked* content, so the worktree got a copy. This release's discovery is the same shape one layer up: the fixture also left `.githooks/` tracked, so a relative `hooksPath` resolved inside the worktree and the test stayed green for two releases while the shipped wiring was inert. The fixture now untracks both, which is what a real adopted vault looks like.
- **Load-bearing is proven, not asserted.** CI reinstates each of the three historical bugs in turn — relative `hooksPath` (this release), the hook resolving `engine/` from the worktree root (v1.28.1), and no hook installed at all (v1.32.0) — and requires a worktree commit to succeed ungated for each. A test for this class is worth nothing unless it goes red for the bugs that actually happened.
- **The hook's "engine not initialized — skipping" branch was left as `exit 0`,** against the reporter's suggestion. By the engine's own rule (`adopt-lib.sh`) a missing `engine/` is *consumer state* — a fresh clone before `submodule update --init` — not an engine asset, and blocking that clone's first commit offers no remedy discoverable from inside a hook. It was the branch that hid the v1.28.1 instance, but it hid it *in worktrees*, which this fix makes unreachable; the inertness class is now covered by a detector that can run at any time rather than by a branch that only fires once things are already broken.
- The sibling question of whether `.githooks/` should be tracked is answered here for the gate's purposes: **the gate's correctness must not depend on it either way.** That is what the absolute path buys.
- Reported upstream from a consumer vault through `engine-proposal` as a defect report; reproduced before any shape was chosen.

## [1.34.0] — 2026-07-27

Minor — a proposal's slug now **round-trips**: the engine records every arriving proposal in `PROPOSALS.md`, cites it as a `Proposal:` commit trailer when it ships, and `engine-proposal.sh status` answers "what happened to mine?" from the engine checkout alone. Closes the one outcome a consumer could never observe — a **decline**. Adopt with `bin/adopt.sh` or `update.sh`.

### Added
- **`PROPOSALS.md` — the round-trip ledger, written on ARRIVAL rather than at resolution.** Every handoff block already carried a `slug:` and nothing used it as a correlation key: zero slugs appear anywhere in this file's history, so releases credited *the channel* (`engine-proposal`, seven mentions) while never identifying *the proposal*. A consumer's only recourse was keyword-grepping this repo's commit subjects with guessed terms.
  - **The decline is the half that forced an engine-side artifact.** Intake records accepted and rejected findings in the engine-dev vault, which a consumer cannot read and must not need to; the only surface both ends share is this repository. So a proposal considered and declined looked identical, forever, to one nobody had started — "not in the CHANGELOG" — and the reporter's only rational behaviour was to keep re-sending it.
  - **Row on arrival, edit on resolution.** The incoming proposal put the ledger write at resolution, where a rejection has no branch, no commit, no trailer and no release — so the CI check it specified could never fire on the single case the whole feature exists for, leaving it to a human remembering. That is the discipline that already failed. Writing first also makes **`unknown` mean something**: no row = the engine never received it (re-send), which is a different instruction than `open` (received, in progress — don't).
  - Outcomes are `open` / `shipped` / `partially-accepted` / `rejected` / `alias`; a decline **must** carry its reason or lint rejects the row.
- **`Proposal: <slug>` commit trailer**, in the final paragraph beside `Co-authored-by:`. Prose gets reworded; a trailer is grep-stable and lands in *this* repo rather than only in the engine-dev vault.
- **`bin/lint-proposals.sh`**, and one check in it is the load-bearing one: **a `Proposal:` line that git's trailer parser cannot see is a HARD failure, not "no trailer".** Git parses trailers only in a message's last paragraph, so a line written mid-body yields nothing — reproduced: `%(trailers:key=Proposal,valueonly)` returns empty. CI would then demand no ledger row, pass, and the reporter would read `open` forever on a proposal that shipped. Fail-open and invisible from both ends. Grep-based detection has the opposite failure: a commit body already in this history contains `Verified: leaky block -> exit 1`, which is trailer-shaped prose.
  - Also: rows well-formed and unique, aliases resolvable and unchained, `shipped | derived` backed by a real trailer, an explicit `vX.Y.Z` naming a real tag.
  - **A shallow clone is a FAILURE, not a skip.** The trailer checks walk history, so on `fetch-depth: 1` every one of them sees zero commits and goes green — the "check that can never be red" class this repo has now shipped three fixes for. The tool refuses instead, and CI pins that both ways.
- **`engine-proposal.sh status`** — the manual grep, made deterministic. Reports each stashed block as shipped (with the release, *and* whether your pin already has it), merged-not-yet-released, rejected with the reason, partially accepted, open, or unknown. No network.
  - **Resolves against `origin/main`, not the pinned tag.** The submodule is checked out detached at the pin, so a proposal that shipped in a later release is invisible from the worktree and would read as still open — the exact failure being removed. `update.sh` already fetches `origin/main --tags`, so any vault that has ever updated has the refs; `status` prints the horizon it used, so "no record" is never confused with "your refs are stale".
  - **The release is derived, not stored** (`git tag --contains`). The trailer lands on the feature commit but the version is decided at the separate `Release vX.Y.Z` commit that follows, so at trailer-writing time it does not exist — storing it would mean a CI check that cannot pass at PR time. Same principle as `.engine-adopted` being keyed to `git describe`.
  - Two states beyond the four proposed, both real: **merged but unreleased**, and **shipped in a release newer than your pin** — the latter being the trigger to run `update.sh`.
  - Ledger seeded with the three proposals that shipped before the convention existed (v1.24.0, v1.26.0, v1.32.0). Without the backfill, `status`'s first run would have reported all three as unrecorded and invited the consumer to re-send them — the tool's debut reproducing the bug it was built to prevent.

### Changed
- **`stash` is no longer optional, and the skill says why.** A forward-only handoff cannot be re-sent if the block was not kept: of two proposals needing a nudge, only the stashed one could be, and the other had to be reconstructed from an unrelated note that happened to cover the same ground. `stash` now also **rejects a `--slug` that disagrees with the block's own `slug:` line** — they are one key, and letting them diverge means every later lookup silently asks about a different proposal.
- **`status` does not treat the outbox as the source of truth.** `.engine-proposal/` is git-ignored by construction and therefore per-machine, while a vault runs on N machines — so deriving the answer *only* from local files makes an empty outbox look like "nothing outstanding". It says what it actually scanned, and `--slug` queries the ledger for a proposal drafted on another machine.
- **Intake must not rename an incoming slug** to fit engine vocabulary — it is the reporter's only correlation key and renaming severs it silently. A genuinely necessary rename keeps the incoming slug as an `alias` row, which `status` follows; lint asserts targets exist and do not chain.

### Notes
- **The identifier stays flat and consumer-anonymous.** Namespacing it `<consumer>/<slug>` would put the reporter's identity into engine release notes, defeating the scrub the channel exists for. Collisions are therefore possible and are handled by the alias row, never by a silent rename.
- **One acceptance criterion was rejected as unverifiable**: "the identifier carries no consumer-identifying information" cannot be mechanically checked — `scan` catches identifiers *derived from the vault*, but a topical slug can still be identifying. Restated as what is actually checkable (the existing scan passes on a block containing the slug); the rest stays with the skill's genericization pass, where it already lived.
- CI runs the ledger job separately, at `fetch-depth: 0`, so the main job does not pay for full history on every run. Both lint failures were confirmed load-bearing by introducing them and watching them go red.
- Reported upstream from a consumer vault through `engine-proposal`; the intake design-review pass is what moved the ledger write to arrival and replaced the stored release with a derived one.

## [1.33.0] — 2026-07-27

Minor — two fail-open defects found by running the engine: containing one machine-shared surface silently licensed writing the other, and `peers` reported finished sessions as live. Adds the `CLAUDE_SKILLS_DIR` seam. Adopt with `bin/adopt.sh` or `update.sh`.

### Fixed
- **Containing one machine-shared surface silently licensed writing the other.** Redirecting `--settings` is the documented way to contain a throwaway vault, and it flipped a single shared "may wire this machine" flag — which authorised the skills step to repoint the machine's **real** `~/.claude/skills` at the throwaway engine. The settings redirect isolates `settings.json`; nothing about it isolates the skills directory. Those symlinks are what Claude Code loads, so aiming them at a directory that later gets cleaned breaks every engine skill on the machine, and they keep resolving until then — nothing announces it.
  - **One flag per surface** (`ADOPT_WIRE_SETTINGS`, `ADOPT_WIRE_SKILLS`), each gated on *its own* redirect, still decided once in `apply-adopt.sh` and never re-derived by a step. A single flag was the bug: it conflated two surfaces that are contained by two different knobs. Skills now redirect via **`CLAUDE_SKILLS_DIR`**.
  - **Hit on a developer machine, not in CI, and the fixture is why.** The existing containment test overrides `$HOME` *and* redirects settings, so it is more isolated than any real invocation and the gap could not appear. The new step deliberately leaves the real skills path in place. Same shape as the earlier guard that enumerated macOS-shaped temp prefixes and passed everywhere except the runner.
  - Also fixes a latent inconsistency across all three skill-linking call sites. The adoption step and `link-skills.sh` both hardcoded `$HOME/.claude/skills` while `skill-sources.sh` honoured `CLAUDE_CONFIG_DIR` — so on a machine setting that variable, the cold-start bootstrap and adoption wrote to *different directories*, and neither matched where the third tool looked. One rule now: `${CLAUDE_SKILLS_DIR:-${CLAUDE_CONFIG_DIR:-~/.claude}/skills}`.
- **`peers` reported finished sessions as live, and `gc` counted them as not dead.** Lease liveness was purely time-based, so a session that had cleanly integrated and been garbage-collected still appeared as a live peer for up to `WIKI_LEASE_STALE_MIN` (default two hours) — with `gc` reporting `reaped 0 dead lease(s)` while a provably dead lease sat on disk. A registry that shows ghosts stops being read, and it looks *more* authoritative as the stale age climbs.
  - **Structural evidence first, clock second.** A session that finished leaves proof: `integrate` merged its branch and `gc` removed both the worktree and the branch. When both are gone the lease cannot describe a live writer, whatever its heartbeat says. Deliberately conservative — a worktree still on disk (a *crashed* session), a branch that still exists (unintegrated commits), or a lease recorded against the canonical checkout are all "not proven" and fall through to the existing heartbeat test, so crashed sessions are still reaped exactly as before. CI pins both directions.
  - **`lease` recorded the wrong worktree when run from outside the vault.** It took the CWD's git toplevel, which is an unrelated repo if the verb is called from elsewhere. Harmless while the field was decorative; not harmless once liveness depends on it, so it now prefers the worktree `ensure` keyed to the session. Found by the new test, not by inspection.

## [1.32.0] — 2026-07-27

Minor — the pre-commit gate shipped in v1.28.0 **never installed on any vault**: its adoption step resolved its own bundled template one directory too high, found nothing, and exited 0. Fixes the path, and makes the silent-skip class it belongs to impossible. Adopt with `bin/adopt.sh` or `update.sh`.

### Fixed
- **An adoption step's own bundled asset could go missing and the step reported success.** `adopt.d/30-vault-git-hooks.sh` resolved its template as `$ENGINE/../scaffold/pre-commit`, but `apply-adopt.sh` sets `ENGINE` to the engine **root** and the template ships at `$ENGINE/scaffold/pre-commit`. One directory too high, so the step probed the *consumer's* vault root, matched its `[ -f "$TMPL" ] || exit 0` guard, and exited 0 with no output.
  - **Effect: the v1.28.0 write-time gate has been inert on every vault for four minor releases.** No `.githooks/pre-commit` was written and `core.hooksPath` was left unset, so the concurrency guard, the link-integrity gate and the foreign-boundary gate were all absent at the pre-commit call site — on precisely the vaults that adopted the releases advertising them. CI still enforced; the pre-commit leg did not exist. Wider than first reported: `new-wiki.sh` does not install the hook either, so vaults **scaffolded** since v1.28.0 were ungated too, not only updated ones.
  - **`4aa3b95` fixed the template's own worktree-inert bug without anyone noticing the template was never being copied anywhere.** Two silent failures stacked: a gate that would have skipped in a worktree, inside a step that never installed it.
- **The reporting behaviour was the class, and it is the half that mattered.** `apply-adopt.sh` cannot distinguish "did nothing because nothing was pending" from "did nothing because its own precondition misresolved" — `rc=0` with empty stdout is the correct and common result for an idempotent step on a converged machine. It then stamped `.engine-adopted`, so the fast path engaged; `--check` said "nothing pending", and `wire-machine.sh --check` reported the machine converged. Every available signal said adopted; nothing was.

### Added
- **`bin/adopt-lib.sh` — `require_engine_asset`, and the rule it encodes.** Two kinds of missing thing need opposite responses, and both used to be written `|| exit 0`:
  - **consumer state** (a git repo, a settings file, a hook the vault wrote itself) → `|| exit 0`; absence is information, a legitimate no-op.
  - **engine asset** (a scaffold template, the skills dir, one of the engine's own scripts) → hard fail naming the **resolved** path; absence is a packaging or path bug and there is no correct silent response.
  - The step knows which guard it is; the adopter never can — so the distinction lives at the call site, not in `apply-adopt.sh`. Rejected making the adopter treat empty output as suspicious: it would be noise on every converged run and still could not tell the two cases apart.
  - **Requires run unconditionally, at the top of a step, above every consumer-state guard.** Ordering is load-bearing, not incidental: below the git-repo check or below the ephemeral-vault guard, a mispackaged engine goes unreported on every vault that isn't a git repo and on every throwaway run — narrowing the detector to exactly the machines least likely to run CI. All three shipped steps now require their assets this way, including two (`session-boot.sh`, `ensure-hook.sh`) that had no guard at all and would have wired a hook command pointing at nothing.
  - The helper lives in `bin/`, not `adopt.d/`, because `apply-adopt.sh` globs `adopt.d/*.sh` — a helper there would run as a step, print phantom `ADOPTED:` lines, and a non-zero exit from it would block the marker forever. Steps source it as `. "${ADOPT_LIB:?}" || exit 3`; the `|| exit 3` is not decoration, since steps run without `set -e` and a failed `source` would otherwise let the step carry on — reintroducing the silent skip at the root of the mechanism.
- **`bin/lint-adopt-paths.sh` — mechanical backstop.** Two narrow checks over `adopt.d/`: no path derived **above** the engine root (`$ENGINE/..` is the consumer's vault), and every **literal** `$ENGINE/<path>` resolves in the checkout. The first rule alone catches the original bug. Deliberately narrow: a "smart" version chasing dynamic paths like `$SRC/$name` would either false-positive on every one of them or be loosened until it could no longer fail — a check that can never be red is decoration, which is the same defect class. The limit is stated in the script rather than left to be discovered.
- **A failed adoption step now reaches the USER, not only the model.** `apply-adopt.sh` always exits 0 (it must never block session start) and its output lands in `additionalContext` under `suppressOutput` — model-only. So a broken engine still rendered the ordinary green `wiki-engine vX ✓` banner, and whether a human heard about it depended on the assistant choosing to mention it. `session-boot.sh` now folds `⚠ engine adopt: N step(s) FAILED` into the `systemMessage` banner. Shipping a fail-loud path whose loudness is model-only would have been half a fix.

### Notes
- **No marker/epoch machinery was added, because the self-healing property already holds.** The incoming proposal asked for one, fearing a vault marked with an affected version would fast-path past the corrected step forever. It cannot: `.engine-adopted` is keyed to `git describe` of the pinned engine, and the only way to *receive* the corrected step is to move the pin — which makes `adopted != pinned` and busts the fast path. Independently, `update.sh` checks out the new tag and then re-execs the **new** `adopt.sh`, which calls `apply-adopt.sh --force` and ignores the marker outright. Verified behaviourally and pinned by a regression test in CI (stale marker must re-run · current marker must fast-path · `adopt.sh` must force), so a future "adopt once ever" optimisation cannot quietly remove the property.
- **This is *not* the "self-updating tool applies one release late" case** (see the v1.31.0 entry). A change to `update.sh`'s own body lands one release late; a change to `adopt.d/` does not, because `update.sh` checks out the new tag *first* and re-execs `adopt.sh` from the updated checkout. This fix takes effect on the release that carries it.
- **Add-only is unchanged, and both halves are now pinned in CI**: an existing `.githooks/pre-commit` is never overwritten, and a `core.hooksPath` aimed elsewhere is never stolen. A consequence to be aware of: a vault therefore keeps whatever template it adopted, forever. The two content greps that report a hook predating the guard are the current compensation; a version-stamped template with a drift notice is the follow-up.
- **CI gained three steps, and the load-bearing ones were confirmed by reinstating the bug** and watching them go red — the path checker and the behavioural install test both fail with the original `$ENGINE/..` restored. The negative direction is asserted too: with the template renamed, the step must exit non-zero, name the path it looked for, and leave `.engine-adopted` unwritten so the next session retries.
- Reported upstream from a consumer vault through `engine-proposal`, whose intake design-review pass is what rejected the marker machinery before it was built.

## [1.31.0] — 2026-07-27

Minor — `update.sh` advances the engine repo page's provenance when it bumps the pin, converting a perpetual `refresh` item into an honest `verify` one while never touching the `verified:` stamp; plus a fix for adoption guards that let throwaway vaults wire themselves into the machine's real settings and skill symlinks. Adopt with `bin/adopt.sh` or `update.sh`.

### Added
- **`update.sh` now advances the engine repo page's provenance when it bumps the pin.** A vault that documents the engine it consumes re-stales that page on *every* release, so the `refresh` item reappeared immediately and reliably — three times in one session. The bump removes the churn **without losing the signal**, because the two staleness axes are independent: `refresh` compares provenance to the clone, `verify` compares `verified.against` to `sources.sha`. Advancing provenance alone silences the first and **trips the second** — the page's pointer is current, its content is unconfirmed, which is a more precise description than "refresh" and exactly what verified-stale means. Verified empirically before building on it.
  - **`verified:` is deliberately not touched.** That field asserts a human or agent read the repo and confirmed the page; writing it mechanically would fabricate the one signal the vault refuses to fabricate, converting an honest *unconfirmed* into a false *confirmed*. The content pass stays manual and stays queued. `update.sh` says so explicitly rather than leaving it to be inferred.
  - Matches pages by `sources.repo`, never by filename, and derives the repo name from the submodule's remote — so the engine hardcodes no consumer's naming.

### Fixed
- **Ephemeral vaults were wiring themselves into the machine's real config, because the guard could never fire.** `adopt.d/10` skipped a throwaway vault only when `CLAUDE_SETTINGS` was set — but `apply-adopt.sh` *exports that variable unconditionally*, defaulting it to the real settings path. The test was therefore always true and the guard always passed: every scaffold-and-adopt against a temp vault left a permanent `SessionStart` hook in the real `settings.json`. Isolation now means **"points somewhere other than the real file"**, not "is set".
  - **`adopt.d/20` had no guard at all, and its failure is worse.** It repoints `~/.claude/skills/*` — the symlinks Claude Code actually loads — so adopting a throwaway vault aimed every engine skill at a directory that later gets cleaned. They keep resolving until then, so nothing announces the breakage; the skills simply vanish at some later date.
  - **The decision now lives in `apply-adopt.sh` (`ADOPT_WIRE_MACHINE`), not in the steps.** Two in-step attempts each failed silently and differently: the first could never be false, and the replacement enumerated *macOS-shaped* temp prefixes that did not match a CI runner's `…/work/_temp/…` — so it passed locally and let the runner wire itself. One decision, one place, consulted by both steps; adding a third machine-touching step now inherits it instead of re-deriving it.
  - Third instance in one session of a check whose result could not vary (see the entries for the worktree gate and the always-red `integrate`). CI now drives `apply-adopt.sh` itself and pins both directions: an ephemeral vault must not touch the real settings or symlinks, **and** genuinely isolated wiring must still work — the second half matters, because a guard that is merely broad is the same defect facing the other way. The runner's own path shape is what exposed the second bug; it is now part of the test.

## [1.30.0] — 2026-07-27

Minor — `engine-proposal` gains the **defect path**: a bug hit while running the engine in a consumer vault now has a documented route and a block shape of its own, and the skill fires on bug phrasing rather than only on "improvement". Skill text only; adopt with `bin/adopt.sh` or `update.sh`.

### Added
- **`engine-proposal` now documents the DEFECT path, not just the improvement path** (`§1b`, plus intake guidance in `§6`). A consumer vault is where engine bugs actually surface — it runs the engine all day — and it is the one place that cannot fix them: editing the pinned `engine/` submodule in place is not a fix but a time bomb, since the next `update.sh` moves the pointer straight past it. The channel already existed; nothing told a reader that a *bug* travels down it, and every trigger phrase said "improvement" or "idea", so the skill would not fire on "I found a bug in the engine". It does now.
  - **Separate the observation from the prescription.** A reporter's suggested fix can be wrong while the bug is entirely real, so the block carries them as different fields and the intake side is told to treat the fix as a hypothesis. The worked example is this engine's own issue #19: it correctly identified that a dropped terminator lost the last item, and prescribed treating the missing terminator as an integrity failure — which would have **rejected payloads whose hash matched**, forcing another paste over exactly the lossy channel the tool exists to survive.
  - **Failure shape sets urgency, not adjectives** — `fail-closed` (refuses, loses nothing) · `fail-open` (proceeds while looking correct) · `data-loss`. Fail-open is the severe one precisely because nothing surfaces it; three separate defects of that shape shipped in this engine, and each looked exactly like success.
  - **Confirm the bug is still live at the pinned version.** A defect can be fixed *incidentally* by unrelated work and stay open on paper for days, because the change that fixed it never cited it — which is what happened to #19. Intake is correspondingly told that "no longer reproduces" is not a close: find the commit that fixed it and pin it with a regression test first, since a fix nobody aimed at is the one no test covers.
  - **The scrub is harder for a defect, and skimping is tempting**, because the material that makes a report useful — error output, stack traces, command lines, paths — is exactly the material carrying absolute paths, vault and org names, and usernames. The guidance is to scrub while keeping the reproduction *runnable* (consistent placeholders) and to **declare redactions**, so a gap reads as deliberate rather than forgotten. Verified against the real gate: a defect block quoting a reproduction path fails the scan closed on three findings, and passes once genericized.

## [1.29.1] — 2026-07-27

Patch — `ensure` could silently hand back the shared working tree and report success, switching the concurrency isolation off unobserved. Adopt with `bin/adopt.sh` or `update.sh`.

### Fixed
- **`ensure` could silently hand back the canonical checkout and report success — turning the isolation off without anyone noticing.** Three linked defects, found by the tool failing on the reference vault immediately after the concurrency work shipped:
  - **`.gitkeep` placeholders made every worktree permanently un-retirable.** `retire_worktree` treated *any* `git status` output as uncommitted work, but `adopt.sh` drops a `.gitkeep` into each empty node folder — in every worktree, always. So `gc` refused forever, and worktree directories accumulated. The dirty check now ignores those placeholders (and expands directories with `-uall`, since an empty folder is invisible to git anyway) while still refusing on real untracked content, which it now *names* instead of merely counting.
  - **An orphaned directory then blocked `worktree add`.** Once a checkout survived while its gitdir went away, the path was occupied but untracked by git, `add` failed on "already exists", and `ensure` fell through. It now detects that state — path present, absent from `worktree list` — and **moves the directory aside** (`…orphaned-<timestamp>`) rather than deleting it, because it may hold untracked work and no path is worth losing files to free.
  - **The fallback now exits non-zero.** It still prints the canonical path so an existing caller degrades rather than breaks, but returning the *shared working tree* while reporting success is precisely how isolation disables itself unobserved. `checkpoint` now checks the status. The commit `guard` remains the backstop and is not a substitute: the filesystem race happens while **editing**, long before anything reaches a commit.
  - Pinned by CI in all four directions — placeholder must not block retirement, real untracked work must, an orphan must be recovered with its files preserved, and a genuine failure must exit non-zero while still printing a usable path.

## [1.29.0] — 2026-07-27

Minor — the status line gains a **context-usage gauge that names the action** (`ctx 88% — checkpoint now`), so compaction is something to get ahead of rather than discover mid-task; plus two fixes to recipes and defaults that reached further than their job. Additive; the status line remains opt-in. Adopt with `bin/adopt.sh` or `update.sh`.

### Added
- **The status line reports context-window usage, and names the action rather than the number.** `ctx 42%` while there is room, `ctx 72% — checkpoint soon` in amber, `ctx 88% — checkpoint now` in red. Compaction is a thing to get *ahead* of: once `checkpoint` has run the session is disposable and a fresh one starts with the vault as its handoff, so the expensive case is discovering the ceiling mid-task with uncommitted state. Read from `context_window.used_percentage`, which Claude Code pre-calculates, and **truncated rather than rounded** so 84.9% never escalates a band. The 5-hour rate limit appears only past 80% — a number that is always on screen and never actionable is one people stop reading.
  - Degrades to the previous row on a client that does not send the field, with no `jq`, and on null / non-numeric / non-JSON input; always exits 0, because a status line that breaks is worse than one that is absent. CI asserts the bands *and* every degradation path.

### Fixed
- **CI recipes no longer write the developer's real global git config.** These `run` blocks are deliberately extracted and executed locally to verify them — that practice caught four real bugs the same day — but `git config --global` then targets the **workstation's** `~/.gitconfig`, not a disposable runner's. It silently replaced a machine's git identity, and two release commits were authored as `CI <ci@example.com>` before anyone noticed; git never announces whose name it is about to use. Steps now redirect to a throwaway `GIT_CONFIG_GLOBAL` first, mirroring the existing `CLAUDE_SETTINGS` isolation. **A CI guard enforces it**: any step calling `git config --global` without redirecting first fails the build, so the mistake cannot return by way of a newly added step.
  - The guard scans executable lines only — comments legitimately *discuss* the forbidden command, including the ones explaining why it is forbidden — and exempts itself by marker. Both exclusions were found the honest way: the first draft failed on a clean tree, which is precisely the always-red failure mode it exists alongside.
- **`new-wiki.sh` no longer needs a machine-wide `protocol.file.allow=always`.** Scaffolding from a local `--engine-url` requires git's file transport for submodules, disabled by default because of **CVE-2022-39253** (a hostile `.gitmodules` can make cloning an untrusted repo read arbitrary local paths). The documented workaround was to set it **globally**, which then applies to every clone of every repo on that machine, forever, to serve one scaffold command. The exception is now scoped to the single `submodule add`, and only when the URL really is a local path; the global setting has been dropped from CI and is no longer needed anywhere.

## [1.28.2] — 2026-07-27

Patch — `gc` no longer leaves a `wt/*` branch behind after every successfully integrated session. Adopt with `bin/adopt.sh` or `update.sh`.

### Fixed
- **`gc` judged branch containment against the wrong reference, so it kept every branch it should have deleted.** It used `git branch -d`, which compares against the branch's **upstream** (`origin/main`) rather than local `main`. A session branch that `integrate` had just fast-forwarded into local `main` therefore reported *"not fully merged"* whenever `main` had not been pushed yet — which is the normal state mid-session. The result was a `wt/*` branch accumulating after **every** session, harmless once and untenable at the session counts this concurrency work exists to support. Containment is now asked directly (`merge-base --is-ancestor <branch> <main>`), which is the actual question, and only then is the branch removed. Verified both directions: an integrated branch is deleted with `main` unpushed and no remote configured at all; an unintegrated branch is still kept.

## [1.28.1] — 2026-07-27

Patch — the vault gate was **silently inert inside a worktree**, which is where `checkpoint` commits, so it skipped exactly the commits it was meant to cover; and `integrate` counted untracked files as dirty, refusing on essentially every real vault. Adopt with `bin/adopt.sh` or `update.sh`.

### Fixed
- **The vault gate was silently inert inside a worktree — so it skipped exactly the commits `checkpoint` makes.** A `pre-commit` that resolves `engine/bin/lint.sh` from `git rev-parse --show-toplevel` finds nothing in a linked worktree, because `git worktree add` never populates submodules. The hook then took its "engine not initialized, skipping" branch and exited 0. Since `checkpoint` has committed from a worktree by design since v1.8.0, every one of those commits bypassed the gate entirely — while the canonical checkout, where almost nothing is committed, was faithfully gated. `scaffold/pre-commit` now derives the **canonical** root from the shared git common dir and runs both the guard and the lint from there. Adoption warns any vault whose existing hook still resolves from the worktree root.
  - Found by dogfooding the v1.28.0 guard: the hook announced "submodule not initialized" from inside a worktree that was working perfectly.
  - **The first regression test for this was false and passed with the bug reinstated.** The fixture created `engine/` as ordinary tracked content, so the worktree received a copy and the gate ran — hiding the one condition that matters. It now ignores `engine/`, reproducing the submodule's absence, and was confirmed to fail when the old resolution is restored. A second instance of a fixture inheriting the implementation's blind spot.
- **`integrate` treated untracked files in canonical as "dirty" and refused.** Adoption leaves empty node folders (`queries/`, `raw/assets/`, …) and the RAG index untracked there **by design**, so the check was red on essentially every real vault — and a check that is always red is one that gets bypassed. It now inspects tracked modifications only (`status --porcelain -uno`), which is the correct semantic: a fast-forward can clobber uncommitted edits to tracked files and cannot touch untracked ones. CI now asserts both directions.

## [1.28.0] — 2026-07-27

Minor — a **concurrency model for vaults with more than one writer**: per-session isolation is now enforced by a pre-commit guard rather than merely offered, sessions can declare and see each other's intended paths, and integration to `main` is serialized under a lock. Additive; existing single-session vaults are unaffected (`WIKI_WORKTREE=0` opts out entirely). Adopt with `bin/adopt.sh` or `update.sh` — adoption installs the vault's pre-commit hook if it has none.

### Added
- **A concurrency model for more than one session (or agent) writing a vault at once.** `vault-worktree.sh` gains `guard`, `lease`, `peers` and `integrate`, and the isolation it already provided is now enforced rather than merely offered. Motivated by a real incident: two sessions worked one vault, one ran `git add -A`, and it swept the other's finished-but-uncommitted work into an unrelated commit — then a `reset` intended to repair that removed the peer's *next* commit, because the tree had moved between checking and acting.
  - **The failure needs four layers, because each one is blind to what the next catches.** Isolation (`ensure`) is the only thing that stops the *filesystem* race — two sessions editing one file is last-writer-wins on disk **before git is involved**, so no commit-time lock can help. But isolation that is merely available gets skipped, so `guard` refuses a commit made in the canonical checkout, wired from the vault's `pre-commit`. Canonical is distinguished from a worktree by asking git (`--git-dir` vs `--git-common-dir` resolve alike only in the main checkout), never by matching paths.
  - **`lease` / `peers` are advisory on purpose.** A lease that *refused* overlap would block the common, harmless case of two sessions touching one index file, and git already adjudicates real conflicts correctly at merge. Their job is to make a collision course visible while re-planning is still cheap. The session banner reports live peers, because `guard` only fires at *commit* time — by then the editing has already happened somewhere.
  - **`integrate` serializes the one genuinely shared step.** Under an atomic lock it rebases the session branch onto `main` **inside the session's own worktree**, so a conflict lands where it can be resolved instead of leaving canonical mid-merge for everyone, then fast-forwards `main`. Distinct exit codes let a loop or agent branch: **1** dirty, **2** not in a worktree, **3** conflict, **4** lock timeout. A lock whose owner stopped refreshing is broken after 30 min so one crashed session cannot wedge the rest.
  - **Liveness is heartbeat-based, not pid-based** — the recorded pid belongs to the helper script, which exits immediately; only a session continuing to touch its lease proves it is alive. `gc` reaps dead leases so `peers` never accumulates ghosts.
- **`scaffold/pre-commit.tmpl` + `adopt.d/30-vault-git-hooks.sh`** — the guard is *installed* rather than remembered. **Add-only:** an existing `.githooks/pre-commit` is never overwritten (a vault may have customized it, and silently replacing someone's hook is how hooks get disabled); when one exists without the guard, adoption reports the line to add. `core.hooksPath` is set only when unset, never stolen from a vault that aimed it elsewhere.

### Fixed
- **`vault-worktree.sh peers` exited 1 when it succeeded.** A trailing `[ "$n" -eq 0 ] && echo ...` became the branch's exit status, so finding peers — the normal case — looked like a failure to any caller. The kind of bug that only surfaces once something scripts against it.
- **The pre-commit gate reported the wrong vault.** It preferred an inherited `$WIKI_PATH` over the repo actually being committed to, so a commit refused in vault A was announced as a refusal in vault B. It now derives the canonical root from the shared git common dir. Caught by dogfooding: the guard correctly blocked a scratch vault while naming the real one.

## [1.27.1] — 2026-07-27

Patch — `lint-links.sh` no longer reads a multi-backtick code span as a real link, so documentation *about* the wikilink syntax stops being reported as a stub. Adopt with `bin/adopt.sh` or `update.sh`.

### Fixed
- **`lint-links.sh` no longer mistakes a multi-backtick code span for a real link.** The stripper handled only single-backtick spans, but CommonMark lets a code span use N backticks so it can contain runs of fewer — and ``` ``[[wikilink]]`` ``` is the natural way to write a *literal* link in prose. A single-backtick-only pass ate the delimiters and left `[[wikilink]]` looking like a genuine link, so documentation about the link syntax was reported as a stub. Runs of three, two, and one are now stripped longest-first.
  - **Found by dogfooding within minutes:** the first project page written *after* the gate shipped tripped it, which is as good an argument as any that a gate has to be run against real prose and not only against fixtures.
  - Pinned by a new CI step asserting the gate in **both** directions — a near-miss must fail, a genuine stub must not, and a link inside a 1/2/3-backtick span must be invisible. Confirmed load-bearing by removing the double-backtick handling and watching the step fail.

## [1.27.0] — 2026-07-27

Minor — the gates-at-zero set is complete: a **link-integrity gate** that errors only on links which were *meant* to resolve, and an opt-in **foreign-boundary gate**, both reading consumer-specific values from a new vault seam (`$WIKI/.wiki-gates.conf`). Additive — the link gate ships enforced at zero on an existing vault, and the boundary gate is inactive until a vault supplies patterns. Adopt with `bin/adopt.sh` or `update.sh`.

### Added
- **`bin/lint-links.sh` — the link-integrity gate, plus the vault seam both consumer-specific gates read from.** Completes the gates-at-zero set: `lint.sh` now runs link-integrity and foreign-boundary alongside the boundary/provenance presence checks it already enforced.
  - **It does not error on dangling links, and that is the design.** Per `SCHEMA.md` a dangling `[[link]]` *is* a legitimate stub marker, so a gate failing on all of them would be permanently red or would demand an allowlist edit for every forward reference — which is how a gate stops being read. The defect worth catching is narrower: a link that was **meant** to resolve. A dangling target that nearly matches a real slug is an **error**; one resembling nothing stays a warning.
  - **Near-miss is three tests, because no single one covers the real failures.** Normalized equality catches case/punctuation drift; edit distance ≤2 catches ordinary typos; a **component-run** test catches the rename shape. The third is not redundant — the vault's own historical break, `[[project-pi-cluster]]` against `pi-cluster`, scores only ~0.71 similarity and is missed by *any* edit-distance threshold safe enough to enforce. Verified against all three shapes plus a genuine stub as a negative control.
  - **Links inside code spans and fenced blocks are skipped** — `` `[[wikilink]]` `` is documentation about the syntax, not a link. On the reference vault this alone removed 8 of 19 dangling targets with no allowlist involved, including `[[a]]`, `[[links]]`, and `[[slug]]`.
  - **Scope is the flat non-raw node folders.** Root hubs and `raw/` are excluded: `log.md` is append-only history that legitimately cites pages since renamed or tombstoned, so gating it would make history un-writable. Note this is strictly wider than `lint-memory.sh`, which only ever saw `memory/` — the vault-wide dangling population was roughly double what that reported.
- **The vault seam, `$WIKI/.wiki-gates.conf`** — optional, `key = value`, **parsed and never sourced** (a config file that can execute code is a config file that can own the machine running the gate). `external_refs` names targets that must never resolve here — another boundary's pages, engine files, skill names — so a permanent cross-boundary reference reads as deliberate instead of as rot a later session tries to "fix". `foreign_boundary_patterns` names the denylist file. Absent config means engine defaults; the engine names no consumer's strings, per the generic-seam rule.
- **The foreign-boundary gate** — the motivating case for the whole project: a personal-boundary vault mechanically rejecting work-org identifiers rather than relying on a human noticing during an import.
  - **Its patterns file is git-ignored by design**, and `scaffold/gitignore.tmpl` now ships that entry. Naming the forbidden strings in a *tracked* file would write the other boundary's identifiers into this vault's permanent history — committing precisely what the gate exists to keep out. The cost is real and is handled rather than hidden: a fresh clone starts unarmed, so an unarmed gate reports **`not armed`** instead of passing silently, because otherwise "no patterns configured" and "no violations found" are indistinguishable.
  - Matches report the file, the line number, and the **pattern** — never the matched text, which would put the foreign string straight into CI logs.

## [1.26.3] — 2026-07-27

Patch — the upkeep queue no longer parks the vault's self-page as perpetually stale; `huggingface_hub` advances to 1.25.1, and a CI smoke test pins `crossover`'s fail-closed contract against regression. Adopt with `bin/adopt.sh` or `update.sh`; `update.sh` re-syncs the vault's `.rag/venv` to the new pin automatically.

### Changed
- **`huggingface_hub` pinned 1.24.0 → 1.25.1** in `scaffold/rag-requirements.txt`, clearing the update `doctor.sh` had been flagging (engine issue #2). Verified by **install *and* use** across the **whole supported range**, per the pinned-deps rule: fresh venvs on Python 3.12.13, 3.13.14 and 3.14.6 each installed the full pinned set and produced real 768-dim, fully non-degenerate `bge-base` embeddings offline. Cosine was **identical on all three and identical to the 1.24.0 baseline measured the same way**, which is the result that matters here — the bump does not perturb embedding output, so vaults keep their existing `.rag` index instead of silently drifting into vectors that no longer compare against what was already built.
  - **Both 1.25.0 and 1.25.1 were published the same day this bump was taken**, with the `.1` arriving hours after the `.0` — the shape that usually means the `.0` was hot-fixed. That is the reason for measuring against a baseline rather than only checking that the install succeeded.
  - Also confirmed the one internal this repo now depends on: `constants.HF_HUB_CACHE` resolves to the same documented path under both versions, so the model-cache resolution added in v1.26.0 (`rag_embed.hf_default_cache`) is unaffected. The offline re-run read the durable cache and wrote **zero** bytes back, and no legacy temp cache was recreated.
  - The header comment in `rag-requirements.txt` still claimed the stack was verified on 3.13 alone; it now records the range actually exercised.

### Fixed
- **`upkeep.sh scan` no longer parks the vault's self-page in the queue forever.** A vault that documents its own repo has one `repos/` page whose clone *is* the vault. Its sha-vs-HEAD staleness test is structurally unsatisfiable: recording the fresh sha is itself a commit, which advances the very HEAD the page is compared against, so the page re-stales the instant it is refreshed. The item could never be drained — permanent noise in a queue whose whole point is draining to empty, and the kind of always-there row that trains a reader to skim past the queue. Only the **sha branch** is suppressed, and only for that page: a **tagged** self-page still compares tags, which do not move on every commit, so real drift is still reported. Matched by resolved physical path rather than by name, so nothing consumer-specific is baked in and a symlinked vault still matches. `verify` needed no change — its staleness keys off `sources.sha`, which the refresh commit updates in the same breath, so the stamp stays current.
- **`crossover`'s fail-closed contract is now pinned by a CI smoke test.** Issue #19 reported that an export block missing its trailing `##END` dropped its last item and then aborted under `set -u` on an empty hash array. Both halves were already fixed *incidentally* by the v1.25.0 split-export rework — which moved the last-item flush to EOF and gave the bundle computation an explicit empty guard — but nothing had been written to close the issue, so nothing stopped the regression. The test pins the property rather than the flush: **integrity rides on the per-item sha256 and the batch bundle hash, never on the block's framing.** That is exactly what the original bug violated, by making the last record's fate depend on the single line most likely to be lost over the copy-paste channel the tool exists to survive. Three assertions — an intact block verifies; the same block with `##END` stripped **still** verifies (unchanged payload ⇒ unchanged verdict); a truncated payload fails **closed** with `status incomplete`, the item named `hash-mismatch`, and nothing written to the destination. Confirmed load-bearing rather than assumed: the `run` block was extracted from `ci.yml` itself and executed, then the EOF flush was removed to recreate the pre-rework defect, which fails the second assertion with the exact issue symptom.
  - CI-only — nothing a pinned consumer runs, so this lands untagged and rides along in this release.

## [1.26.2] — 2026-07-26

Patch — pinned `onnxruntime` advanced to 1.28.0; verified by install *and* embed across the supported Python range, alongside a release-tooling fix. Adopt with `bin/adopt.sh` or `update.sh`; `update.sh` re-syncs the vault's `.rag/venv` to the new pin automatically.

### Changed
- **`onnxruntime` pinned 1.27.0 → 1.28.0** in `scaffold/rag-requirements.txt`, clearing the update `doctor.sh` had been flagging every session. Wheels exist for the whole supported range (cp312/cp313/cp314), so this is not the wheel-propagation lag that makes a fresh bump look like an incompatibility. Verified by **install *and* use**, not install alone, across the **whole supported range**: fresh venvs on Python 3.12.13, 3.13.14 and 3.14.6 each installed the full pinned set and produced real 768-dim embeddings offline from the durable model cache, with identical cosine on all three — so the vectors agree across interpreters and are not zeros. The floor matters and is easy to skip when it isn't installed locally: `uv venv --python 3.12` fetches a standalone interpreter without touching the system Python. CI still does not install the RAG stack, so this coverage is local-only.

### Fixed
- **The release workflow no longer truncates its title mid-word or leaks markdown into it.** `cut -c1-60` produced `v1.26.0 — local model weights now live in a **durable, engine-chosen c` and `v1.26.1 — two backwards-compatible fixes to consumed components: \`rag-`. Every release before v1.26.0 happened to open with a short clause, so the bug shipped unnoticed for a dozen tags. The title is now the summary's first clause as plain text: markdown stripped, split on punctuation **followed by whitespace** (so `rag-build.sh` doesn't split at its own dot), length capped at a word boundary with an ellipsis, and headings/bullets skipped so a section with no lead summary can't title the release `### Added`. Verified by executing the workflow's own block against the existing CHANGELOG sections for v1.22.0–v1.26.1 plus empty/heading-only/fallback inputs.
  - CI/release infrastructure only — nothing a pinned consumer runs, so this lands untagged and rides along in the next functional release.

## [1.26.1] — 2026-07-26

Patch — two backwards-compatible fixes to consumed components: `rag-build.sh`'s cross-boundary skip no longer **fails open** on a boundary outside the old hardcoded pair, and the engine no longer points at a consumer memory note that a freshly-scaffolded vault does not have. Adopt with `bin/adopt.sh` or `update.sh`.

### Fixed
- **`rag-build.sh`'s cross-boundary skip no longer fails open on an unrecognized boundary.** `vault_boundary()` matched the vault's declared boundary against a hardcoded `("personal", "work")`; anything else fell through to `None`, and `None` switches the skip off entirely. So the one automated cross-boundary guard was disabled on precisely the vaults that had adopted a new boundary — a page carrying a *foreign* `boundary:` got embedded into recall instead of skipped. Demonstrated before/after on a throwaway vault: a `boundary: work` page indexed into an `engine-wiki` vault (3 files, 0 skipped) now skips correctly (2 files, 1 skipped), with `personal` unchanged. Any well-formed token is now accepted; an unparseable declaration is reported on stderr and scanned past rather than silently accepted, and a genuinely absent boundary still means "no filter" since there is nothing to compare against.
- **The engine no longer points at a vault node that need not exist.** `CLAUDE.md`, `SCHEMA.md`, and seven skills cited `[[lesson-no-claude-in-hooks]]` — a *consumer* memory note. `scaffold/` seeds no lessons, so in every freshly-scaffolded vault that link resolved to nothing, and the always-on router handed the model a dangling pointer for its most important safety rule. `lint-memory.sh` never caught it because it only scans `$WIKI/memory`, not `engine/`. Engine files now reference **the Hard safety rule in the engine's own `CLAUDE.md`**, which states the rule in full — so the guidance is self-contained, per the generic-seam rule that the engine composes behaviour rather than depending on consumer content. A vault may still keep a fuller write-up; nothing in the engine depends on one.
  - Also corrects two outright mis-citations: `wiki-adopt` and `wiki-onboard` cited the *hooks* lesson to support a **secrets** rule.

## [1.26.0] — 2026-07-26

Minor — local model weights now live in a **durable, engine-chosen cache** instead of OS-reaped temp, so recall stops breaking on the reaper's schedule; `engine-proposal` gains a **pre-push diff review**; and every skill's automation caveat now states its actual reason instead of a blanket hook ban. Additive — existing vaults migrate their cache automatically and offline on the next `rag-setup.sh`. Adopt with `bin/adopt.sh` or `update.sh`.

### Added
- **`skills/engine-proposal/SKILL.md` §6 — review the diff before you push.** Intake gained a design-review pass in v1.25.0, but the lifecycle then ran straight from "build" to "ship", so nothing reviewed the *implementation*. The design pass and the acceptance criteria it produces are both derived from the design, as are the tests written from those criteria — so a defect outside the design's frame is invisible to all three. First use of the gate proved it: the RAG cache fix below had a sound reviewed design and passed every acceptance criterion, while running its migration side effect during a *probe* for a library that wasn't installed.
  - Points at the **host's diff-review tool** (`/code-review`) rather than the design-critique skill, which by its own positioning redirects narrow diffs elsewhere; **gated** on the same conditions as the design pass (on-disk contract, safety gate, default flip, filesystem/network side effects), since CI already covers the mechanical layer.
  - The skill's automation note now matches the engine's actual safety rule: **in-session by default, automate behind the recursion guards** (re-entry sentinel, concurrency bound, termination) rather than a blanket ban on headless spawns. The target is runaway agent generation, not `claude -p`.

### Changed
- **Every skill's automation caveat now states its actual reason.** Seven skills carried some variant of "in-session only — never a hook", which read as a blanket ban on headless `claude` and contradicted the engine's own rule: the target is *runaway agent generation*, not `claude -p`, and a deliberately-initiated spawn is legitimate when it carries a re-entry sentinel, is concurrency-bounded, and terminates. Blanket phrasing also flattened three genuinely different constraints into one, so a reader could not tell which applied — or, worse, would refuse a sound bounded-loop design by citing the wrong rule. Each site now names its own:
  - **Structural / recursion** (`checkpoint`, `crossover`, `wiki-repo`, `wiki-adopt`, `wiki-onboard`, `engine-proposal`) — the ban is on a hook firing on an event its own child can re-trigger, which is exactly what made a SessionEnd hook running `checkpoint` a fork-bomb. Bounded, deliberately-initiated runs are fine; `wiki-repo` now names a scheduled staleness refresh as a legitimate example.
  - **Consent** (`checkpoint` pruning, `wiki-context` promotion, `wiki-onboard` native-memory deletion) — these need a human judgement about what is worth keeping, so no sentinel or concurrency bound makes them safe to automate. A *stronger* constraint than the recursion one, and previously indistinguishable from it.
  - **Deterministic and therefore already hook-safe** (`rag-build.sh` in `checkpoint` §5, the engine tools in `update`) — both previously claimed they must never be hooked while stating in the same breath that they never spawn `claude`. Per the engine's rule, deterministic tools may be wired freely; it is the surrounding LLM skill that stays in-session, and for `update` the real reason is that advancing a pin is a confirmed judgement call.

### Fixed
- **Local model weights now land in a durable, engine-chosen cache instead of OS-reaped temp.** `rag-setup.sh` provisioned two artifacts with two different lifetimes and pinned only one: the venv at `$WIKI/.rag/venv` is durable, but the weights went wherever the installed library defaulted — for `fastembed`, `tempfile.gettempdir()/fastembed_cache`. When the OS reaps temp (macOS clears per-user `/var/folders/.../T`; systemd-tmpfiles reaps `/tmp`), the weights vanish while the venv survives, and the next `rag-build.sh` fails closed on a missing model. Failing closed was correct; recurring on the OS's schedule was not — and it surfaced at the worst moment, at the end of `checkpoint` with the session's notes already committed, recoverable only by a network download.
  - **Resolved in one place.** `rag_embed.py` now picks the cache and sets the backend's env var before the library is imported. That module is the single seam `rag-setup.sh`, `rag-build.sh`, and `recall.sh` all share — three separate processes, so setting it per-caller would have left one of them on the old default and re-created the same failure on the query path.
  - **`RAG_MODEL_CACHE`**, default `${XDG_CACHE_HOME:-$HOME/.cache}/wiki-engine/models`. Machine-global because the weights are machine-scoped and identical across vaults; set the variable for vault-local (`$WIKI/.rag/models`). Precedence `env > .rag/config.json > default`, mirroring how `model`/`lib` already resolve, so a forgotten env var is recovered from config rather than silently resolving elsewhere than the prefetch did.
  - **Upgrades adopt, they don't re-download.** An existing vault's weights are moved from the legacy temp location into the durable cache. `rag-build.sh`/`recall.sh` force `HF_HUB_OFFLINE=1`, so re-fetching would have broken recall for anyone who upgraded offline while perfectly good weights sat in temp.
  - **Only `fastembed` is relocated.** The HF-backed libs (`model2vec`, `sentence-transformers`) already default to a documented durable path that is shared with every other HF tool on the machine — relocating them would *reduce* sharing and force a redundant download. They move only on an explicit `RAG_MODEL_CACHE`, via `HF_HUB_CACHE` (not `HF_HOME`, which also relocates the token file), and their effective path is recorded either way.
  - **Inspectable.** The resolved path is written to `.rag/config.json` as `model_cache` and reported by `doctor.sh`, which now flags a missing or empty cache instead of letting it first surface mid-checkpoint. An unwritable cache fails naming the path — the engine never falls back to temp, which would restore the original bug while appearing fixed.

## [1.25.0] — 2026-07-24

Minor — `engine-proposal` gains the **intake** half: what the engine-dev end does with an arriving proposal, starting with a design-review pass *before* a shape is chosen. Additive (skill text only); adopt with `bin/adopt.sh` or `update.sh`.

### Added
- **`skills/engine-proposal/SKILL.md` §6 Intake (engine-dev session)** — the skill previously documented only the authoring half, so intake was ad hoc: the receiving session went straight from a `HANDOFF` block to building. A proposal *is* the design input for the build, and a gap found at intake costs a paragraph while the same gap found mid-build costs a format change with artifacts already in flight. The v1.24.0 crossover work is the worked example: the proposal never named how a destination holding one block learns the batch's shape (→ the `##MANIFEST`), nor that a re-paste of a landed block must be idempotent (the naive accumulator regresses a verified item to `exists-skipped` — a repair path that degrades on retry), nor what happens when the new metadata is itself damaged. All three change the wire format.
  - **Gated, not universal** — run the pass when a proposal touches a wire/file format, a protocol, an on-disk contract, or a safety gate, or when it flips a default; skip it for additive doc/skill-text.
  - **Named skill, generic fallback** — it points at a rigorous critique skill by name (`scrutinize`) behind an existence check (`~/.claude/skills/scrutinize`), and carries an inline, engine-generic checklist for vaults that install no such skill. The engine therefore *composes* the review without *depending* on a consumer skill (cf. the generic-seam rule) — a named hint, never a hard requirement.
  - Findings, **accepted and rejected**, are recorded in the resulting project's Key decisions; the description gained intake triggers ("act on this proposal", "here is a HANDOFF block") so the skill fires on the receiving end too.

## [1.24.0] — 2026-07-24

Minor — **`crossover export` now emits one transport block per item by default**, so the reliable copy-paste path is the default one. Backwards-compatible on import (blocks from older engines still import); adopt with `bin/adopt.sh` or `update.sh`.

### Changed
- **`bin/crossover.sh export` splits transport, one block per item.** The copy-paste channel drops content by **total paste volume**, not per-item size: in a real multi-item migration every 3-item block lost 1–2 items — including its two *smallest* (37 and 44 base64 lines) — while every single-item block survived, and the v1.19.1 column-wrapping that rescued large *single* items did nothing for multi-item blocks. The batch stays the unit of integrity: every block carries the same batch id + bundle hash plus a `##MANIFEST` of the batch's ordered `(sha256, path)` pairs, so one block is enough to know the whole batch. **`--bundle`** reproduces the old single-block output (a default flip, not a capability removal) and warns when it bundles more than one item; **`--block N`** re-emits just one block of the same batch — pass the same full path list — to repair a single lossy paste without re-sending the rest. Rejected alternatives: a `--split` flag defaulting off (leaves the failing path as the default, discovered only after the failures it prevents) and a size-threshold auto-split (the evidence is volume-per-paste, so the lost items would have fallen under any per-item threshold).
- **`import` accumulates blocks into the batch.** Blocks may arrive in any order, across separate pastes and sessions; `.crossover/<id>.inbound` is the accumulator and `.crossover/<id>.manifest` persists the batch shape, so the receipt always covers the **whole batch** — never-received items are reported `missing` — and prints the outstanding items on stderr. A re-paste of a block that already landed byte-identically is **idempotent** (previously it would have flipped a verified item to `exists-skipped`). A single stream containing several blocks is fine; blocks from two different batches in one paste are refused. `finalize` is unchanged: still gated on one `all-verified` receipt whose bundle matches what was sent, so a partial arrival still cannot authorize a delete.

### Fixed
- **`export` no longer truncates a batch's outbound ledger before validating its arguments** — a bad `--block` argument would otherwise wipe the origin's record of what the batch is. `finalize` now fails with a clear message on an empty outbound ledger instead of a bash unbound-variable error.
- **`import` tolerates a uniformly indented or space-padded paste** — markers and header keys are matched after trimming surrounding whitespace, not only inside the base64 payload (a chat client that indents the block no longer hides `##ITEM`/`bundle`). A block whose `##MANIFEST` is shorter than its declared `count` is warned about and ignored rather than trusted, and the bundle hash remains the gate.

## [1.23.0] — 2026-07-24

Minor — a new **`engine-proposal`** skill (a boundary-safe channel for a *consumer* vault to propose an engine improvement upstream to the engine-dev vault), plus a fix so ephemeral vaults no longer pollute a machine's real `settings.json`. Additive; adopt with `bin/adopt.sh` or `update.sh`.

### Added
- **`engine-proposal` skill** — genericizes + boundary-scrubs a consumer vault's engine-improvement idea into a self-contained, copy-pastable kickoff block the engine-dev session can act on with **zero** consumer-vault access, and creates **no node** in the consumer vault. Solves the recurring leak: a consumer keeps discovering engine ideas soaked in private/domain context, and hand-scrubbing them for handoff is inconsistent and misses identifiers. Forward-only — it *originates* a new idea that never was a consumer node — so unlike `crossover` there is no integrity handshake and nothing is deleted; the two skills share only the boundary gate, and both descriptions carry a mutual disambiguation clause.
- **`bin/engine-proposal.sh`** — the deterministic gate the skill leans on. `scan` derives the consumer's own identifiers from the vault (git remote slug, directory name, git `user.name`/`user.email`) and flags any literal appearance in a drafted block, plus universal private-shaped patterns (home paths, emails, a non-generic `boundary:` tag, and secret assignments — reusing the `crossover` secret-scan shape); it **fails closed** (exit 1) so a scrub the model believed clean can't silently ship a leak. `stash` writes an optional git-ignored `.engine-proposal/<slug>.outbox` scratch copy for traceability (self-heals the vault's `.gitignore`). No `claude`, no network, no node creation; in-session only.
- **`scaffold/gitignore.tmpl`** — ignores the transient `.engine-proposal/` outbox on new vaults (the `stash` subcommand appends it to an existing vault's `.gitignore`).

### Fixed
- **Ephemeral vaults no longer pollute a machine's real `~/.claude/settings.json`.** The `SessionStart` boot path self-installs its own hook through the add-only `ensure-hook.sh`, whose dedup keys on the *exact* command string — and that command embeds `WIKI_PATH=<vault>`. So scaffolding/adopting a *throwaway* vault (test, CI, scratchpad) against the default settings target wrote a **unique, un-reapable** boot hook into the user's live settings; each such run left a permanent extra entry, and every one fired its own preflight banner at session start (six-plus duplicate banners observed). `adopt.d/10-session-boot-hook.sh` now **skips wiring** when the vault lives under an ephemeral root (`$TMPDIR`, `/private/tmp`, `/tmp`, `/var/folders`, `*/scratchpad/*`) **unless** the caller isolated `CLAUDE_SETTINGS` to its own file — so a real vault still wires, an isolated test still writes to its temp file, and an un-isolated throwaway wires nothing. The CI smoke test now exports `CLAUDE_SETTINGS="$RUNNER_TEMP/settings.json"` so the recipe is safe to copy-paste locally. See [[lesson-ephemeral-vault-settings-pollution]].

## [1.22.1] — 2026-07-24

Patch — `bin/upkeep.sh` stale-detection is now **tag-aware**, plus a latent frontmatter-parse fix. Backwards-compatible; adopt with `bin/adopt.sh` or `update.sh`.

### Fixed
- **Tag-aware refresh detection** — a *tagged* repo page (`sources.ref` != `sources.sha`) now compares its recorded ref against the clone's latest tag (`git describe --tags --abbrev=0`), so a clone sitting a commit past the release tag (e.g. a docs-only commit) is no longer flagged as a false-positive `refresh`. *Untagged* pages (`ref == sha`) still compare sha vs `HEAD`. Fixes the spurious `refresh:wiki-engine` the drainable-upkeep loop surfaced.
- **`sources.repo`/`ref`/`sha` extraction handles the block-list dash form** (`  - repo: x` with the key on the list-item line), not only a key on its own indented line. Previously a page whose slug differed from its repo name resolved to the wrong clone (or none) — masked only because every current page's slug equals its repo name.

## [1.22.0] — 2026-07-24

Minor — a **`verify`** skill that packages the verification-pass procedure the v1.21.0 tools (`verify-status.sh`, `upkeep.sh`) enabled. Additive; adopt with `bin/adopt.sh` or `update.sh`.

### Added
- **`skills/verify/SKILL.md`** — run a *correctness* pass on `repos/` pages: find the work (`verify-status.sh --todo` / the upkeep queue), confirm the page against the real repo at its recorded sha, fix any drift **and the source repo if the drift originated there** (fix-at-source), then stamp the `verified:` block — only after genuine confirmation. Distinct from `wiki-repo` (freshness re-ingest when the sha moved) and `checkpoint` (session curation): `verify` confirms correctness at the current sha. Documented in `USAGE.md`.

## [1.21.0] — 2026-07-24

Minor — the two remaining legs of the vault-upkeep trilogy: a **`verified:` correctness signal** (*engine-evidence-verified*) and a **drainable upkeep queue** (*engine-drainable-upkeep-loop*). Additive; adopt with `bin/adopt.sh` or `update.sh`.

### Added
- **`verified:` frontmatter convention** (SCHEMA.md) — an optional block (`date` / `by` / `against`) asserting a human or agent confirmed a page's content correct, separate from freshness (`sources.sha` vs `HEAD`). A page can be fresh-but-unverified or verified-but-stale. **Invalidation is by provenance, not a clock:** a repo page's stamp is *current* only while `verified.against == sources.sha`, so a `wiki-repo` refresh auto-demotes it to stale — the signal can't outlive the content it vouched for, and the check stays offline/deterministic.
- **`bin/verify-status.sh`** — reports verified / stale / unverified across `repos/` pages (plus any opt-in non-repo page carrying a `verified:` block). `--todo` emits the slugs needing a pass (the drainable work-list the upkeep loop consumes); `--check` exits 1 if any repo page is unverified or stale. No network, no `claude`.
- **`bin/upkeep.sh`** — a drainable maintenance queue where a live artifact (`.upkeep/queue.tsv`) IS the work-list: `scan` (re)builds it from vault state — stale repo pages (recorded `sources.sha` ≠ local clone HEAD) + un-verified pages (via `verify-status.sh --todo`); `next`/`done` drain it one item per iteration until empty. **Honors the no-`claude`-in-hooks rule structurally:** increment 1 has no spawn (the in-session agent or a human drives next→act→done), and a re-entry sentinel (`UPKEEP_DEPTH`) + an atomic mkdir lock are in place to bound any future automated driver, which must stay human/cron-initiated, sentinel-guarded, and terminating (never self-requeue). `.upkeep/` is git-ignored (derived, rebuildable).

## [1.20.0] — 2026-07-24

Minor — `bin/lint.sh` gains two **vault-invariant gates** so the umbrella lint doubles as an enforced write-time gate (the first increment of the pleejr-wiki *engine-gates-at-zero* project: hold invariants at zero, no warn-baseline). Additive and backwards-compatible for any vault that already satisfies them; adopt with `bin/adopt.sh` or `update.sh`.

### Added
- **`bin/lint.sh`** — two new checks, both hard errors (exit 1):
  - **boundary present** — every content-node page (the non-`raw/` node folders enumerated in `scaffold/node-dirs.txt`) must declare a `boundary:` in frontmatter. Generalizes the memory-only boundary check to projects/repos/concepts/entities/notes/comparisons/queries; root hubs (`CLAUDE.md`/`index.md`/`log.md`/`README.md`) and `raw/` captures are exempt (not nodes).
  - **provenance present** — every `repos/` page must carry a `sources:` block with `ref:` + `sha:`, so freshness (recorded vs live `HEAD`) stays checkable.
  - Both are universal invariants (no consumer-specific values), so they ship engine-default-on. Consumer-specific gates — a foreign-boundary denylist and link-integrity with a stub allowlist — are deferred behind a vault seam (they need per-vault config + a stub-vs-broken-link rule).

## [1.19.2] — 2026-07-24

Patch — make the `crossover` payload survive real copy-paste. v1.19.0 emitted each file's base64 as one multi-thousand-character line, which terminals/chat clients mangle or truncate. Backwards-compatible on import; adopt with `bin/adopt.sh` or `update.sh`.

### Changed
- **`bin/crossover.sh`** — export now writes the payload as **64-column wrapped base64** between a `##DATA` marker and the next item marker, instead of one long `data <b64>` line. Import accumulates the wrapped lines and **strips any stray whitespace/CR** before decoding, so a reflowed or re-indented paste still reconstructs the exact bytes (verified: a deliberately whitespace-mangled block decodes identically). The legacy single-line `data` form is still accepted on import for any block already in flight.

## [1.19.1] — 2026-07-24

Patch — tighten the `crossover` export secret-scan, which was too broad: it matched the bare words `secret`/`token`/`password` anywhere, so a workflow note that merely *discusses* secrets in prose (e.g. "secrets are never synced") was wrongly refused. Backwards-compatible; adopt with `bin/adopt.sh` or `update.sh`.

### Changed
- **`bin/crossover.sh`** — the export scan now flags secret *assignments* (`key : value` / `key = value` with a ≥6-char value) plus literal key material (`AKIA…`, PEM `BEGIN … PRIVATE KEY`), not bare keyword mentions. Real leaks (`api_key: sk-…`) are still blocked; prose about secrets passes. Added a **`--reviewed`** flag to skip the scan after a human has confirmed a file, for the rare genuine false positive. Documented in `skills/crossover/SKILL.md`.

## [1.19.0] — 2026-07-23

Minor — a new **`crossover`** skill + `bin/crossover.sh` tool for migrating vault pages to another vault that never shares a machine (the deliberate manual boundary crossing), over a copy-paste text channel with end-to-end integrity. Additive; adopt with `bin/adopt.sh` or `update.sh`.

### Added
- **`skills/crossover/SKILL.md`** — three-mode handshake (export → import → finalize) with a scope-classification gate (move / copy / stay) so consumption machinery is never moved, and a copy mode for dual-purpose pages that must stay at the origin.
- **`bin/crossover.sh`** — deterministic transport: `export` emits a base64 paste block (single-line, fence-safe) with a per-item sha256 + a batch bundle hash, secret-scanning each file first; `import` re-verifies every hash, writes files, flips `boundary:` to the destination's, and emits a receipt; `finalize` **soft-deletes only on a bundle-hash match** and sweeps `[[links]]` to dated tombstones (never a silent deletion). Per-batch `.crossover/` ledgers make a migration resumable; a lossy paste fails closed so it can never authorize a wipe. No `git`, no `claude` — the calling session commits removals through the normal branch→PR flow (git history is the recovery path).
- Documented in `USAGE.md` (Skills) and listed in `README.md`.

## [1.18.1] — 2026-07-22

Patch — bump the pinned RAG embedder deps and collapse the numpy environment-marker split by raising the supported Python floor to 3.12. Backwards-compatible for the vault (node model / frontmatter unchanged); a vault whose `.rag/venv` is on Python 3.11 or below must recreate it on 3.12+ (`rag-setup.sh --force`). Adopt with `bin/adopt.sh` or `update.sh`.

### Changed
- **`scaffold/rag-requirements.txt`** — single `numpy==2.5.1` (was a 3.10–3.11 `2.2.6` / ≥3.12 `2.5.1` marker split; the old `<3.12` line carried a stale numpy `doctor.sh` kept flagging as a pending bump). `huggingface_hub` 1.23.0 → 1.24.0. Now targets Python 3.12–3.14 (verified install + bge-base 768-dim embed on 3.13); 3.11 and below are dropped because numpy 2.5.x requires >=3.12.
- **`bin/rag-setup.sh`** — the self-healing interpreter floor `MIN_PY` is 3.10 → 3.12; the `choose_python` candidate list and the out-of-range hint/message strings are updated to 3.12–3.14 to match.
- **`README.md`** — the RAG prerequisite is updated to Python 3.12–3.14.

## [1.18.0] — 2026-07-22

Minor — a generic **external skill-source** mechanism so a machine can declare (and be offered) skill repos beyond the engine's own. Closes the cold-machine gap: a fresh machine with no skills cloned now gets offered to install them. Additive; adopt with `bin/adopt.sh` or `update.sh`.

### Added
- **`bin/skill-sources.sh`** — clone + link a machine's declared external skill repos from `~/.claude/skill-sources` (`<git-remote> [dir]` lines; `<dir>` defaults to `~/Documents/repos/<basename>`). `--check` reports missing (no network). Generic — the engine names no repo; the machine declares them.
- **`bin/session-preflight.sh`** now checks `~/.claude/skill-sources` (local, dir-existence only — no fetch) and, when a declared source isn't cloned, adds a banner fragment + an ACTION telling the assistant to offer `skill-sources.sh`. This is what offers to pull a consumer's skills on a cold machine.
- **`skills/wiki-adopt`** gains step 4b — ask for external skill repos, record them in `~/.claude/skill-sources`, and install them via `skill-sources.sh` — seeding the mechanism at adoption so a cold machine self-serves.

## [1.17.0] — 2026-07-22

Minor — a generic engine-only `update` skill, and a `session-checks.d` extension seam so a consumer surfaces its own session-start checks in the one banner. Replaces v1.16.0's skills-specific nudge with a generic drop-in mechanism (keeps the engine boundary-agnostic). Additive; adopt with `bin/adopt.sh` or `update.sh`.

### Added
- **`skills/update`** — engine-only "catch up this machine's engine": `doctor` freshness → offer `update.sh` (on confirmation) → `wire-machine --check` → converge → relink the engine's own skills. Distributed by `link-skills.sh`. Generic — it never touches a consumer's separate skill repos or their tag system.
- **`bin/session-preflight.sh` — `session-checks.d` seam:** runs executable drop-ins in `~/.claude/session-checks.d/` (deterministic; must not call `claude`) and folds each into the SessionStart banner (first stdout line = compact fragment, rest = action/notes). Lets a consumer skill repo surface its own "first run / catch up" beside engine freshness without the engine hardcoding it.

### Changed
- **`bin/session-preflight.sh`** — the v1.16.0 skills-specific catch-up block (which read `~/.claude/skill-tags`/`.wiki-catchup` and assumed a consumer `update` skill) is **replaced** by the generic `session-checks.d` seam. A consumer now ships that check as a drop-in; the engine stays generic.
- **`USAGE.md` / `README.md`** document the `update` skill and the `session-checks.d` seam.

## [1.16.0] — 2026-07-22

Minor — the session-start banner now nudges toward the `update` skill: a first-run "pick your skills" prompt and a staleness "catch up" hint, both computed **locally** (no fetch — offline-safe, no startup latency). Additive; adopt with `bin/adopt.sh` or `update.sh`.

### Added
- **`bin/session-preflight.sh`** gains a deterministic skills catch-up nudge, active only when the `update` skill is installed (`~/.claude/skills/update`). Two local signals: **first run** (no `~/.claude/skill-tags`) → prompt the user to pick a skill set via `/update`; **staleness** (last catch-up older than `WIKI_CATCHUP_DAYS`, default 7) → suggest `/update`. No network — it reads two markers the `update` skill maintains (`skill-tags`, `.wiki-catchup`), so session start stays instant and works offline. Surfaces in the session banner (via the existing status cache) and as an ACTION/NOTE line for the assistant.



Minor — adoption is now **idempotent**: a new `wire-machine.sh` converge verb wires a machine to an already-cloned vault (the second/Nth-machine path), and `wiki-adopt` is reframed from one-shot to re-run-safe. Additive; adopt with `bin/adopt.sh` or `update.sh`.

### Added
- **`bin/wire-machine.sh`** — idempotent "make THIS machine ready for the vault at `$WIKI_PATH`": engine-submodule init, skill links, `WIKI_PATH`, the always-on `CLAUDE.md` import, `.rag` runtime, and feature-adoption (via `adopt.sh`). Add-only and re-run-safe; `--check` previews and exits 0 when already converged. This is the previously-missing "wire an existing clone" verb — the second-machine case `wiki-adopt` used to dead-end on ("if a vault exists, stop").
- **`bin/lint-docs.sh`** — usage-doc coverage gate (run in `engine-ci`): every skill is documented in `USAGE.md`, and every `bin/*.sh` `USAGE.md` references actually exists. Keeps adoption docs from drifting as verbs are added.
- **`bin/link-skills.sh --check`** — dry-run reporting what would link/repoint (exit 1 if pending), so `wire-machine --check` reports skill-link state accurately instead of always "pending".

### Changed
- **`skills/wiki-adopt`** reframed one-shot → idempotent converge: it detects state and either scaffolds+wires (no vault yet) or just wires an existing clone (new step 3b), and is safe to re-run. Removed the "if a vault exists, stop" dead-end.
- **`bin/new-wiki.sh`** delegates all machine wiring (skills, `WIKI_PATH`, `CLAUDE.md` import, `.rag`) to `wire-machine.sh` — one source of wiring truth shared by scaffold and adopt — and now also runs feature-adoption, so a freshly scaffolded vault gets the SessionStart boot hook wired.
- **`.github/workflows/ci.yml`** runs `lint-docs.sh`.
- **`USAGE.md` / `README.md`** document `wire-machine.sh`, the second-machine flow, and idempotent adoption.

## [1.14.0] — 2026-07-22

Minor — the `index.md` Projects buckets are now generated from project-page frontmatter instead of hand-maintained, closing the drift gap that left three closed projects sitting under **Active**. Additive; adopt with `bin/adopt.sh` or `update.sh`.

### Added
- **`bin/gen-projects-index.sh`** — regenerate the `index.md` Projects catalog (Planned/Active/Paused/Done) from `projects/*.md` frontmatter (`status`, `summary`), spliced between `<!-- projects:start -->` / `<!-- projects:end -->` sentinels — the same deterministic scan pattern as `gen-skills-index.sh`. `--check` fails on drift, `--stdout` prints the block, `--wiki DIR` targets another vault. An empty/fresh vault renders the four `_none_` buckets rather than erroring. An unknown `status:` value is surfaced under an `### Other` bucket rather than silently dropped.

### Changed
- **Project pages gain a `summary:` frontmatter field** (the one-line index hook) alongside `status:`; `SCHEMA.md` documents both as the source of the generated buckets. Closing a project is now just flipping `status: done` — the index follows on the next `checkpoint`/lint.
- **`bin/lint.sh`** gains a 5th check — projects-catalog drift (`gen-projects-index.sh --check`) — so a stale index fails lint the same way a stale skills catalog does.
- **`skills/checkpoint/SKILL.md`** now instructs regenerating the Projects buckets from frontmatter (§1 keep `status`/`summary` current, §4 run the generator) instead of hand-editing the index.
- **`scaffold/index.md.tmpl`** ships the `<!-- projects:start/end -->` sentinels with empty buckets so a freshly scaffolded vault is generator-ready and passes lint out of the box.

## [1.13.4] — 2026-07-21

Patch — drop the Claude Code version from the SessionStart banner; v1.13.2 removed the *check* from `session-preflight.sh` but left the *display* in `session-banner.sh`, so `claude code …` kept rendering. Backwards-compatible; adopt with `bin/adopt.sh` or `update.sh`.

### Fixed
- **`bin/session-banner.sh`** no longer computes or prints the `claude code <version>` segment. v1.13.2 dropped the Claude Code staleness *check* from `session-preflight.sh`, but the banner is rendered separately and independently read `$CLAUDE_CODE_EXECPATH` to append `· claude code <ver> ✓` — so the version the removal was meant to retire kept appearing every session. The banner now reports **only** wiki-engine (`wiki-engine <ver> ✓`, or `wiki-engine <ver> · ⚠ <frag>` when stale). Stale comments in `bin/session-boot.sh` that still named "Claude Code + wiki-engine" were corrected to match.

## [1.13.3] — 2026-07-21

Patch — `vault-worktree.sh gc` can now retire a *specific* worktree on demand, and `ensure` is idempotent per session, so `checkpoint` stops leaking a worktree every run. Backwards-compatible; adopt with `bin/adopt.sh` or `update.sh`.

### Fixed
- **`bin/vault-worktree.sh gc` never retired the current session's worktree.** `gc` age-gates on `WIKI_WT_STALE_HOURS` (default 48h), so a worktree `checkpoint` had just created was always "too fresh" to reap — the skill's §0 "integrate then `gc` to retire it" step was a silent no-op, and every checkpoint left its worktree (and branch) behind to accumulate until some run ≥48h later happened to sweep it. `gc` now accepts explicit target paths — `gc <path>…` retires exactly those **now**, regardless of age (clean-only; refuses paths outside `$WIKI_WORKTREE_ROOT`). Bare `gc` keeps the age-gated orphan sweep for crashed-session leftovers. `checkpoint` §0 now calls `gc "$WORK"`.
- **`ensure` spawned a duplicate worktree when called more than once per session.** With no `WIKI_WT_SESSION`, each `ensure` minted a fresh `date-$$` slug, so a second call from `$WIKI_PATH` (rather than from inside the first worktree) created a second, orphaned worktree. `ensure` now defaults the session slug to `$CLAUDE_CODE_SESSION_ID`, so repeat calls within one session reuse a single worktree. Reattaches to an existing session branch (never resetting it) if a prior worktree was retired while holding unmerged commits.

### Changed
- **Branch deletion on retire is now merged-safe.** Retiring a worktree deletes its `wt/*` branch with `git branch -d` (merged-only) instead of `-D` (force), and logs+keeps the branch when it still holds unmerged commits — so committed-but-unintegrated work is no longer silently discarded, matching the "never discard uncommitted work" guarantee already applied to the working tree.

## [1.13.2] — 2026-07-21

Patch — drop the Claude Code version check from `session-preflight.sh`; it crashed the SessionStart banner and duplicated the harness's own update prompt. Backwards-compatible; adopt with `bin/adopt.sh` or `update.sh`.

### Fixed
- **`bin/session-preflight.sh`** no longer checks the Claude Code binary's installed-vs-latest version (section 1). That block crashed the SessionStart banner with `line 58: installed�: unbound variable` and duplicated Claude Code's own built-in update prompt. Preflight now reports **only** wiki-engine staleness. Also drops the now-unused `CC_ENDPOINT` variable and the `curl` dependency — the script is git-only. The shared `summary` status-line var still composes correctly from the wiki-engine fragment alone.

## [1.13.1] — 2026-07-20

Patch — `engine-version.sh` measures staleness **tag-to-tag**, not against `origin/main`'s HEAD, so untagged commits past the latest tag no longer read as a phantom update. Backwards-compatible; adopt with `bin/adopt.sh` or `update.sh`.

### Fixed
- **`bin/engine-version.sh`** compared the pinned commit against `origin/main`'s HEAD, so an untagged docs/CI commit sitting past the latest tag (e.g. the `release.yml` workflow) reported `pinned v1.13.0, latest v1.13.0-1-g<sha> — update available` — a phantom `⚠` the `v1.13.0` banner then surfaced every session, with nothing to adopt (`update.sh` only advances tag→tag). It now compares the pinned tag against the **latest release tag reachable on origin/main** (`git tag -l 'v*' --merged FETCH_HEAD | sort -V | tail -1`): equal ⇒ up to date even when untagged commits sit ahead; strictly newer tag ⇒ the real update; higher pinned tag ⇒ ahead/no action. The staleness the banner/status line show now matches what `update.sh` would actually adopt.

## [1.13.0] — 2026-07-20

Minor — fold the version banner into `session-boot.sh` so it reflects the **current** session's check, and retire the separate banner hook. Additive/behavioral (a `bin/` change + removed `adopt.d/` step); adopt with `bin/adopt.sh` or `update.sh`, no migration — but see the note on removing the old standalone banner hook.

The v1.12.0 banner was its own SessionStart hook that read the staleness cache `session-preflight.sh` writes. Claude Code runs SessionStart hooks without ordering guarantees, so the banner raced the preflight that feeds it and could read a cache a sibling was still writing — showing a **stale verdict** (e.g. `✓ up to date` when a newer tag already existed). Folding the two into one process fixes it at no extra latency (preflight runs every start regardless).

### Changed
- **`bin/session-boot.sh`** now runs `apply-adopt.sh` → `session-preflight.sh` → banner render in one pass and emits a single hook-JSON: `systemMessage` (the banner, to the user) + `hookSpecificOutput.additionalContext` (the adopt/preflight detail, to the model). Because preflight writes the cache immediately before the banner reads it, the banner always reflects this session's check. Falls back to plain stdout (model context) without `jq`.
- **`bin/session-banner.sh`** is now a **pure renderer** — prints the banner text to stdout, no JSON, no hook semantics. `session-boot.sh` calls it and wraps the result in `systemMessage`.

### Removed
- **`adopt.d/40-session-banner-hook.sh`** — the banner is no longer a separate hook; `session-boot.sh` (already the single entrypoint) emits it. Removing the step stops new/bumped vaults from wiring a standalone banner hook.

### Note — removing the old standalone banner hook
A vault that adopted v1.12.0–v1.12.1 has a standalone `session-banner.sh` SessionStart hook wired. Adopt is add-only and won't remove it, but it no longer double-surfaces: `session-banner.sh` now prints plain text, and SessionStart routes a hook's plain stdout to the *model's* context, not the user — so the stale hook degrades to harmless context noise, not a visible second banner. Remove it from `settings.json` for tidiness (the `session-boot` hook now owns the banner).

## [1.12.1] — 2026-07-20

Patch — the status line is now **opt-in**, not auto-wired. With the `v1.12.0` banner as the default user-visible surface, auto-wiring the `v1.11.0` status line too double-surfaced the same verdict. Backwards-compatible; adopt with `bin/adopt.sh` or `update.sh`.

### Removed
- **`adopt.d/30-statusline.sh`** — the step that auto-wired `statusline.sh` as a `statusLine`. Removing it stops new/bumped vaults from getting a status line by default; the **banner** (`session-banner.sh`, `adopt.d/40`) remains the auto-wired default. `statusline.sh` and `ensure-statusline.sh` **stay shipped** — a vault that wants the persistent row wires it manually (`ensure-statusline.sh`). This only stops *auto-adoption*; an existing status line a vault already wired is untouched (adopt is add-only and never removes).

### Changed
- **`USAGE.md`** now documents both surfaces — banner (default) vs status line (opt-in) — and drops the stale "a hook can't reach the UI" framing (a hook *can*, via `systemMessage`; see `v1.12.0`). **`ensure-statusline.sh`** header notes it is opt-in tooling, not an adoption step.

## [1.12.0] — 2026-07-20

Minor — a **user-visible** version banner at session start via the hook `systemMessage` channel, so the verdict reaches the user cleanly without the statusLine. Additive (new `bin/` tool + an `adopt.d/` step); adopt with `bin/adopt.sh` or `update.sh`, no migration.

The v1.11.0 statusLine surfaced the verdict on a persistent row, but the statusLine can be suppressed in a session (e.g. workspace-trust gating) and never renders for some setups. This adds a second, more robust surface that doesn't depend on the statusLine at all. It resolves the long-standing constraint that a SessionStart hook's plain stdout goes only to the model's context (invisible to the user) and its stderr is only user-visible via a non-zero exit that Claude Code renders under a `SessionStart hook error` heading: the **`systemMessage`** JSON field is shown to the user on **exit 0**, with no error heading — the sanctioned clean channel.

### Added
- **`bin/session-banner.sh`** — emits `{"suppressOutput":true,"systemMessage":"…"}` on stdout and exits 0, so Claude Code shows the user a one-line version banner (`wiki-engine <ver> ✓ · claude code <ver> ✓`, or a `⚠` line when stale) in-session at start, with no interaction. Instant and network-free: engine version from `git describe`, Claude Code version from `$CLAUDE_CODE_EXECPATH`, staleness from the cache `session-preflight.sh` writes (empty cache = all current). Degrades to plain stdout without `jq`. Deterministic; never runs `claude`; always exits 0.
- **`adopt.d/40-session-banner-hook.sh`** — adoption step that wires `session-banner.sh` as a `SessionStart` hook (matcher `startup|resume`) via `ensure-hook.sh`, so a fresh install or pin bump surfaces the banner with no manual `settings.json` edit.

### Notes
- Complements, does not replace, the v1.11.0 statusLine: the statusLine is a *persistent* indicator; the banner is a *one-shot* start-of-session announcement. Both read the same `session-preflight.sh` cache, so they always agree. A vault can wire either or both.

## [1.11.1] — 2026-07-20

Patch — `ensure-hook.sh` no longer duplicates a hook when the user's matcher is *broader* than the one being wired. Backwards-compatible; adopt with `bin/adopt.sh` or `update.sh`.

### Fixed
- **`bin/ensure-hook.sh`** matched an existing hook only by an *exact* matcher string, so wiring the engine's canonical `startup|resume` into a vault whose `session-boot.sh` hook used a broader `startup|resume|clear` added a **second** entry — running the boot hook (and its preflight) twice per startup. It is now **coverage-aware**: a hook counts as already wired when the exact command is present under a matcher whose event-token set (split on `|`; empty/absent = match-all) is a **superset of, or equal to**, the requested one. Still strictly add-only — the inverse case (an existing matcher *narrower* than the request) can't be collapsed without editing the user's hook, so it still appends; broaden the request instead.

## [1.11.0] — 2026-07-20

Minor — the version preflight's verdict is now **user-visible** via a Claude Code status line, not just fed to the assistant's context. Additive (new `bin/` tools + an `adopt.d/` step); adopt with `bin/adopt.sh` or `update.sh`, no migration.

A SessionStart hook can only surface `session-preflight.sh`'s staleness report by adding it to the assistant's context (Claude Code never draws hook stdout in the UI), so whether the user ever hears "an update is available" depends on the assistant choosing to relay it — and it may not. The status line closes that gap with a persistent, always-drawn surface.

### Added
- **`bin/statusline.sh`** — the engine's status-line renderer. Prints one bottom row (working dir · model · a color-coded `⚠` when stale — **amber** for a normal update, **red** for a MAJOR/breaking one). Reads its staleness text from a cache `session-preflight.sh` writes, so it does **no network** on the hot path and stays cheap enough to re-render constantly. Degrades gracefully without `jq` or a cache, honors `NO_COLOR`, and always exits 0 (a failing status-line command must not disrupt the session). Deterministic; never runs `claude`.
- **`bin/ensure-statusline.sh`** — the status-line sibling of `ensure-hook.sh`. Because Claude Code allows exactly **one** status line, this can't be additive like hooks; it is conservative instead: sets ours when none exists, self-heals ours if the script path drifts (matched by `--marker`), and **never clobbers a foreign status line** the user configured themselves. Backs the file up before any write; `--check` dry-runs. Deterministic; never runs `claude`.
- **`adopt.d/30-statusline.sh`** — adoption step that wires `statusline.sh` as the status line via `ensure-statusline.sh`, so a fresh install or pin bump surfaces the version verdict with no manual `settings.json` edit.

### Changed
- **`session-preflight.sh`** now also writes a compact one-line staleness summary to a per-machine cache (`${CLAUDE_CONFIG_DIR:-~/.claude}/.wiki-engine-status`; empty file = all current) for `statusline.sh` to read. Always (re)written each run, so resolving a stale pin clears the warning on the next session. Unchanged otherwise — still deterministic, still never runs the `claude` binary.

### Fixed
- **`engine-version.sh`** no longer reports "update available" when the pinned engine is *ahead* of `origin/main` (SHAs differ but `HEAD..origin/main` is empty — e.g. developing on an unpushed branch). It now reports "ahead — no action" and exits 0, instead of a spurious differ-with-0-behind downgrade. Latent before (a pin is normally never ahead), but the new status line made the false `⚠` persistent.

## [1.10.0] — 2026-07-20

Minor — skills now track the pinned submodule, not the cold-start clone. Additive (new `adopt.d/` step); adopt with `bin/adopt.sh` or `update.sh`, no migration.

### Added
- **`adopt.d/20-link-skills-submodule.sh`** — an adoption step that repoints `~/.claude/skills/*` at the vault's **pinned submodule** (`$ENGINE/skills`) whenever a slot doesn't already resolve there. Closes the skills-vs-pin drift: `link-skills.sh` (the cold-start bootstrap) symlinks skills at whatever clone it ran from — a standalone clone, before a vault exists — and nothing repointed them afterward, so `update.sh` (which bumps only the pin) left the *live* skills lagging the pinned engine. Now, because `session-boot.sh` runs `apply-adopt.sh` each session, a pin bump updates tooling **and** skills in lockstep. Idempotent and add-only: only the engine's own skills are touched (a foreign skill symlinked from another repo — e.g. `redteam` — is left alone), a real dir/file in a slot is never clobbered, and it prints only what it changed. Deterministic; never runs `claude`.

## [1.9.0] — 2026-07-20

Minor — engine features that need hook wiring now **auto-adopt into the next session** instead of waiting on a manual `settings.json` edit. Additive (new `bin/` tools + an `adopt.d/` convention); adopt with `bin/adopt.sh` or `update.sh`. This closes the gap that left v1.7.0's `session-preflight.sh` shipped-but-unwired: the engine now owns a single durable entrypoint, and every later feature wires itself through it.

The model: wire **one** SessionStart hook — `session-boot.sh` — and the engine owns the rest. On each session start it auto-applies any adoption steps the pinned engine introduced since this machine last adopted, then runs the version preflight. `adopt.sh`/`update.sh` wire that one hook (and self-heal it), so a fresh install or a pin bump needs no manual hook surgery.

### Added
- **`adopt.d/`** — versioned, **idempotent, add-only** adoption steps (one per feature that needs more than a folder — e.g. a hook). `apply-adopt.sh` runs them in filename order; each prints only what it changed. This is the general mechanism by which a shipped engine feature takes effect in the next session without manual wiring.
- **`bin/ensure-hook.sh`** — the reusable primitive behind adoption: idempotently ensure a hook command is present in a `settings.json` (jq). **Add-only** — matches by exact command string (no dupes), co-locates into an existing matcher entry, backs the file up before any write, and never edits or removes an existing hook. `--check` dry-runs (reports, writes nothing, never creates the file). Deterministic; never runs `claude`.
- **`bin/apply-adopt.sh`** — runs the `adopt.d/` steps against a vault/machine. Version-gated by a per-machine marker (`$WIKI/.engine-adopted`, gitignored) so it's a no-op once the current pin is adopted; `--force` re-runs, `--check` reports pending steps (exit 1 if any). Because every step is idempotent, the marker is only an optimization — a marker-less machine simply runs them once. Deterministic; always exits 0 (a hook must not block session start); a partial failure leaves the marker unset so the next session retries.
- **`bin/session-boot.sh`** — the engine's single SessionStart entrypoint. Runs `apply-adopt.sh` (auto-wire pending features) then `session-preflight.sh` (report Claude Code + wiki-engine staleness). Wire **this one hook** and the engine owns everything after. Deterministic; never runs `claude`; always exits 0.
- **`adopt.d/10-session-boot-hook.sh`** — the first adoption step: self-heals the `session-boot.sh` SessionStart hook (matcher `startup|resume`), so it is put back if ever missing (fresh machine, reset settings).

### Changed
- **`bin/adopt.sh`** now runs `apply-adopt.sh` after ensuring node folders, so "adopting" wires shipped features too — not just folders. `--check` reports pending feature-adoption steps alongside missing folders. **`update.sh` inherits this** (it calls `adopt.sh`), so a `tag→tag` bump both stages the pin and wires the new tag's features.
- **`session-preflight.sh`** is now invoked *by* `session-boot.sh` rather than wired as its own hook. **Wiring `session-boot.sh` supersedes the v1.7.0 manual `session-preflight.sh` hook line** — the boot hook runs preflight for you. A vault that already wired preflight directly can keep it, or replace it with the boot hook (which also carries auto-adoption).
- **Adopt the marker into `.gitignore`** — `$WIKI/.engine-adopted` is per-machine adoption state (settings.json is per-machine), so it should not be committed.

## [1.8.0] — 2026-07-20

Minor — concurrent-session write isolation via git worktrees. Additive (new `bin/` tool + `checkpoint`/`wiki-context` behavior + a `SCHEMA.md` convention); adopt with `bin/adopt.sh`, no migration.

### Added
- **`bin/vault-worktree.sh`** — gives a vault-writing session its own `git worktree` on a `wt/<session>` branch off `origin/main` (own dir + own HEAD, shared `.git`), so two Claude Code sessions pointed at one `$WIKI_PATH` can't clobber each other's edits or move HEAD out from under one another. Two sessions otherwise share one working tree, where simultaneous page edits are silent last-writer-wins on disk *before* git sees them — a filesystem race a lockfile/`pull --rebase` doesn't fix. `ensure` (idempotent, prints the path to write in), `gc` (retire stale/orphaned worktrees, clean ones only), `list`. Deterministic (plain git, no `claude`). Measured cost ~0.4 s / <1 MB — only tracked text is checked out.

### Changed
- **`checkpoint`** now isolates writes first (new §0): `WORK="$($WIKI_PATH/engine/bin/vault-worktree.sh ensure)"`, make all edits/commits/lint against `$WORK`, run engine tooling from canonical (`lint.sh --wiki "$WORK"`) since the submodule isn't checked out in a worktree, then integrate the branch (merge/PR per the vault's convention) and `gc`. RAG rebuilds against canonical `$WIKI_PATH` after integration (the `.rag/` index is untracked, canonical-only).
- **`wiki-context`** documents that reads stay on canonical `$WIKI_PATH` (read-only, no worktree needed).
- **`SCHEMA.md`** — new "Concurrent-session isolation" note + a `vault-worktree.sh` tooling entry.
- Isolation is **always-on** (opt out per vault with `WIKI_WORKTREE=0`), deliberately not gated on detecting a second session: a missed detection would reintroduce the exact clobber, and the cost is negligible.

## [1.7.0] — 2026-07-20

Minor — add `bin/session-preflight.sh`, a version check for a SessionStart hook. Additive (new `bin/` tool); adopt with `bin/adopt.sh` and wire the hook per below.

### Added
- **`bin/session-preflight.sh`** — run from a vault's `SessionStart` hook; deterministic and **never runs the `claude` binary** (version from install metadata, not `claude --version`, so it satisfies the no-`claude`-in-a-hook rule) and always exits 0 so it can't block session start. It reports two things and, when either is stale, prints an ACTION-REQUIRED block telling the assistant to **ask the user before updating** (the hook never prompts or changes anything):
  1. **Claude Code** — installed vs latest stable (official release endpoint), best-effort by install method (Homebrew cask · npm global); on confirm the assistant runs the matching upgrade + advises a restart.
  2. **wiki-engine** — pinned submodule vs `origin/main`, delegated to the sibling `engine-version.sh`; on confirm the assistant runs `update.sh` and commits the bump.

  Wire it:
  ```json
  "SessionStart": [{ "matcher": "startup", "hooks": [
    { "type": "command", "command": "WIKI_PATH=/path/to/vault /path/to/vault/engine/bin/session-preflight.sh" }
  ]}]
  ```

## [1.6.0] — 2026-07-17

Minor — narrow the `claude`-spawn safety rule from a blanket ban to recursion guards. Touches the `CLAUDE.md` router and `SCHEMA.md`, so it ships as a pinned bump; adopt with `bin/adopt.sh`.

### Changed
- **Hard safety rule (`CLAUDE.md`)** reframed around the actual failure mode — *recursion and runaway agent generation* — rather than fearing headless `claude`. Unguarded `claude` spawn from a **lifecycle hook** stays a hard no (the structural fork-bomb trap the `.ai-os` SessionEnd incident hit, ~13.7k sessions). Deliberate headless spawns (human/cron `claude -p` one-shots, subagents) are now permitted **when bounded**: a re-entry sentinel (`CLAUDE_SPAWN_DEPTH`, refuse above a small N), a concurrency cap (lockfile / count), and guaranteed termination (no self-requeuing watch loop). Deterministic hooks (git/file/`curl`, e.g. `rag-capture.sh`) are unchanged — no guard needed, since they can't recurse into `claude`.
- **`SCHEMA.md`** — `rag-capture.sh` note aligned to the revised framing: it runs from a hook with no guard at all, and a guarded `claude` spawn is now the other permitted hook case.

## [1.5.4] — 2026-07-16

Patch — extend the RAG layer to Python 3.14 and make interpreter selection self-healing.

### Fixed
- **RAG couldn't provision on Python 3.14** (a fresh machine's default `python3`). `onnxruntime`/`fastembed`/`tokenizers` already had 3.14 wheels; only numpy blocked it — no single release spans 3.10–3.14 (`2.2.6` has no 3.14 wheels, `2.5.x` requires ≥3.12). Split numpy with an environment marker (`numpy==2.2.6; python_version < "3.12"` / `numpy==2.5.1; python_version >= "3.12"`), so the pinned stack now installs + embeds bge-base (768-dim) on **3.11, 3.13, and 3.14** (all verified).
- `rag_deps_check.py` (doctor + the freshness cron) now **evaluates the `python_version` marker**, so it only checks the numpy pin matching the venv's Python — no spurious "drift" on the bucket that doesn't apply.

### Added
- `rag-setup.sh` **self-heals the interpreter**: when the default `python3` is outside the supported 3.10–3.14 range, it auto-selects an in-range interpreter from PATH or pyenv (what you'd otherwise do by hand on a Python-3.14 machine) before creating the venv; if none exists it prints the model2vec fallback instead of aborting. Ceiling raised 3.13 → 3.14; README prereqs updated.
- Rolls up the untagged `main` hygiene fix since v1.5.3: `bin/__pycache__/*.pyc` is no longer tracked (it re-dirtied the submodule in consuming vaults). Bumping a vault to v1.5.4 clears that noise.

## [1.5.3] — 2026-07-16

Patch — make the optional RAG layer install on current Python (fixes adoption-time recall on 3.13).

### Fixed
- **Semantic recall couldn't provision on Python 3.13.** The pinned embedder stack (`onnxruntime==1.19.2`, `numpy==2.0.2`, …) predated 3.13 and had no wheels, so `rag-setup.sh` failed and the vault fell back to lexical recall. Bumped the pinned set to **fastembed 0.8.0 / onnxruntime 1.27.0 / numpy 2.2.6 / tokenizers 0.23.1 / huggingface_hub 1.23.0** — verified to install and embed bge-base (768-dim) on **both Python 3.11 and 3.13**.
- `rag-setup.sh` now **guides on failure** instead of aborting opaquely: a proactive warning when the venv Python is < 3.10, and on a failed pinned install it prints the remedies (use Python 3.10–3.13, or the onnxruntime-free `model2vec`/potion fallback, whose choice persists in `.rag/config.json`). Recall is optional, so this stays a guided, non-fatal skip.

### Changed
- **Minimum Python for the (optional) RAG layer is now 3.10** — Python 3.9 is EOL (2025-10) and `numpy>=2.1` dropped it. Documented in README Prerequisites and `rag-requirements.txt`. The rest of the engine (skills, `bin/`, scaffolding) is unaffected — it needs only `bash` + `git`.

## [1.5.2] — 2026-07-16

Patch — docs + license for the now-public repo.

### Added
- `LICENSE` — MIT.
- `README` **Prerequisites** section: what to have in place before adopting — Claude Code installed + signed in, git, a POSIX/symlink-capable shell (required); a git-host account + authenticated `gh` for remote creation (recommended; `--remote <url>` or none otherwise); Python 3.9+ for the optional RAG layer; and the up-front boundary/identity decision.

### Changed
- Dropped the specific personal vault name from the README intro now that the repo is public (the engine holds no identity by design). Swept the tree: no identity/account references remain in committed content.

## [1.5.1] — 2026-07-16

Patch — fix the cold-start bootstrap for `/wiki-adopt`.

### Fixed
- **`/wiki-adopt` was undiscoverable on a fresh machine.** Claude Code discovers skills only from `~/.claude/skills/` and `<project>/.claude/skills/`, never a cloned repo's bare `skills/` dir — so `git clone` + `cd wiki-engine` did *not* expose the skill (the `v1.5.0` README instruction was wrong for the first run). Added **`bin/link-skills.sh`**: idempotent symlinker of the engine's skills into `~/.claude/skills/`, non-destructive (an existing link to this engine is kept; a foreign slot is warn+skipped, `--force` to repoint), never calls `claude`. `new-wiki.sh` now calls it instead of its own inline `ln` loop (one implementation, and it no longer silently hijacks a foreign symlink).
- Docs corrected: the adoption flow is now `clone → bin/link-skills.sh → claude (any folder) → /wiki-adopt`, documented in `README`, `USAGE`, and the `wiki-adopt` skill.

## [1.5.0] — 2026-07-16

Additive — one-shot adoption on a fresh machine; adopt with `bin/adopt.sh` (no vault changes required).

### Added
- `skills/wiki-adopt/` — the adoption front door: run once from a standalone engine clone (you start the session, so no recursive `claude` spawn) to drive scaffold → wire the machine → seed. Gathers the vault's boundary/identity/remote, runs `new-wiki.sh` full-auto, points the session at the vault, then chains into `wiki-onboard`. Guarded for **single-vault machines only** (the wiring is global); a dual-boundary machine scaffolds without wiring and scopes activation per-directory.
- `bin/new-wiki.sh` — now **prompts** for the required args (`--path`/`--boundary`/`--email`/`--git-name`) when run interactively, and gained opt-in machine-wiring flags: `--wire-shell [RC]` (append `export WIKI_PATH` to the shell rc), `--wire-claude-md` (append the always-on `@…/CLAUDE.md` import), and `--remote URL` / `--create-remote OWNER/NAME` (+`--visibility`) to add and push the git remote (`gh`). All wiring is idempotent — a pre-existing `WIKI_PATH` export or import line is left untouched with a warning. The closing summary lists what was auto-wired and prints only the steps still left manual.

Design: the deterministic scaffold + wiring stays in `new-wiki.sh`; the skill adds conversational prompting and the in-session onboarding a bare script can't safely do (no `claude` spawn from a script/hook).

## [1.4.2] — 2026-07-15

Patch — docs.

### Added
- `USAGE.md` — day-to-day guide: the loop mental-model, a day in the loop, the skills, a full `bin/` command table, setup/activation (RAG + the capture hook), keeping-current, boundary/safety, and the env knobs. Complements `SCHEMA.md` (spec) and `README.md` (setup).
- `README.md` refreshed (current tool list incl. RAG/capture/doctor/update; points at `USAGE.md`); scaffold README template links `engine/USAGE.md`.

## [1.4.1] — 2026-07-15

Patch — sharper dependency signal + security.

### Changed
- `bin/rag_deps_check.py` (new, shared by `doctor.sh` + the freshness cron): dep freshness now separates **actionable** from **informational**. Actionable (drives exit 1 / opens an issue): a *pinned* dep drifted from or is behind `rag-requirements.txt`, **or** `pip-audit` finds a vulnerability in the RAG requirements closure. Transitive "newer available" is **informational only** — so `doctor`'s exit and the weekly issue stop firing on routine transitive drift (no alert fatigue), while real risk (a CVE, incl. in transitive deps) still alerts.
- `freshness.yml` uses the shared checker + `pip-audit`; opens/updates an issue only when actionable.
- Security audit is scoped to the requirements closure (`pip-audit -r`), so it reports vulns in what the vault runs, never in the audit tool's own deps.

## [1.4.0] — 2026-07-15

Additive — new freshness/update tooling; adopt with `bin/adopt.sh` (no vault changes required).

### Added — keep consumed components current
- `scaffold/rag-requirements.txt` — **pins** the RAG CPU-embedder stack (fastembed/onnxruntime/numpy/tokenizers/huggingface_hub) so `.rag/venv` is reproducible, not floating. `rag-setup.sh` now installs from it (with `RAG_PIP_PKG` as an unpinned override).
- `bin/doctor.sh` — one-shot freshness report: pinned engine vs latest tag + RAG venv drift from the requirements + newer PyPI releases + the embedding model. Deterministic; reports only.
- `bin/update.sh` — apply engine + dep updates in one step: bump the engine to the latest tag *within the same MAJOR*, `adopt`, re-sync the RAG venv. **Refuses a MAJOR bump**; leaves the pin staged, never auto-commits.
- `.github/dependabot.yml` — weekly bumps for the CI's GitHub Actions.
- `.github/workflows/freshness.yml` — weekly cron that flags newer releases of the pinned RAG deps by opening/updating an issue (no `claude`).
- `wiki-context` step 0 now offers `update.sh` (one-step) and points at `doctor.sh` for the fuller check.

Design: *checking* can be automatic (session check, CI cron, Dependabot); *applying* to a vault stays opt-in.

## [1.3.2] — 2026-07-15

Patch — opt-in addition.

### Added
- `rag-capture.sh`: opt-in **transcript path pointer**. With `RAG_CAPTURE_TRANSCRIPT_PATH=1`, records the session's `transcript_path` (from the hook JSON or `--transcript`) as a `Transcript: <path>` line — a **pointer only, never content** — so review-and-promote can open the `.jsonl` in-session to distill from the real conversation, with the boundary/secret gate. Off by default; chat content still never enters the vault or index. `wiki-context` review-and-promote documents the safe use of the pointer.

## [1.3.1] — 2026-07-15

Patch — fix.

### Fixed
- `rag-capture.sh` now handles a **workspace root** (a parent dir of several repos, the common "launch at the parent" pattern). Previously that dir isn't itself a git repo, so capture recorded nothing useful. It now scans immediate child dirs and captures each repo **touched** this session — dirty working tree, or a commit within `RAG_CAPTURE_SINCE` hours (default 12) — one `##` chunk per repo, skipping untouched ones. A single-repo cwd still captures just that repo.

## [1.3.0] — 2026-07-15

Additive — adopt with `bin/adopt.sh` (creates `raw/sessions/`).

### Added — auto-capture (the memory design's "axis 1") + review-and-promote
- `bin/rag-capture.sh` — deterministic session auto-capture: appends metadata (timestamp, repo/branch/HEAD, changed file names, recent commit subjects, optional `--note`) to `raw/sessions/YYYY-MM.md`. **Never file contents/diffs/secrets.** Reads a SessionEnd hook's `cwd` from stdin. **The one script safe to run from a hook** — it never invokes `claude`, spawns an agent, or recurses (the safe inverse of the `.ai-os` fork bomb). Example SessionEnd hook in SCHEMA.
- `wiki-context` gains a **review-and-promote** step: skim new `raw/sessions/` entries and propose (human-gated) promotions to `memory/`, then prune the promoted raw. In-session only.
- `checkpoint` treats `raw/sessions/` as a distill input and prunes promoted session blocks.
- `recall.sh` weights curated notes above raw: `raw/` chunks get a `RAG_RAW_WEIGHT` (default `0.80`) penalty so the auto-captured pile never drowns curated hits.
- `raw/sessions/` added to `node-dirs.txt` (disposable scratch, distinct from the immutable `raw/articles|papers|transcripts`).

## [1.2.2] — 2026-07-15

Patch — fix.

### Fixed
- `lint.sh` and `lint-memory.sh` now prune the git-ignored `.rag/` dir (like `engine`/`.git`/`.obsidian`). Without this, a RAG-provisioned vault's `.rag/venv` vendored package markdown tripped the soft-wrap and dead-link checks, failing `checkpoint`'s lint. Derived sidecar is never linted.

## [1.2.1] — 2026-07-15

Patch — quality tune + fix. Existing vaults: `rag-setup.sh --force` to adopt the new default model, then `rag-build.sh` (the index re-embeds automatically when the model changes).

### Changed
- Default local embedder is now **`fastembed` + `BAAI/bge-base-en-v1.5`** (contextual, 768-dim, ~210 MB) instead of static `model2vec` — markedly better recall (test scores ~0.3 → ~0.6–0.7). model2vec/potion remains a lighter opt-in via `RAG_PIP_PKG`/`RAG_LOCAL_MODEL`.
- `rag_embed.py` honors a pinned library (`RAG_LOCAL_LIB` or `.rag/config.json` `lib`) so build and query never probe the wrong backend; auto-detects otherwise.

### Fixed
- Chunk line pointers now skip leading blank lines — a page's intro chunk points at its real first line (e.g. the `# Title`), not the blank above it. `##` sections were already exact.
- Incremental reuse is keyed on `(file sha, model)`, so changing the embedding model correctly invalidates and re-embeds the index (no mixed-dimension corruption).

## [1.2.0] — 2026-07-15

Additive — adopt with `bin/adopt.sh`; existing vaults gain the runtime via `bin/rag-setup.sh`.

### Added — self-contained, packaged semantic recall
- `bin/rag-setup.sh` — provision a **git-ignored venv at `$WIKI/.rag/venv`** with a small CPU embedder (default `model2vec` + `minishlab/potion-base-8M`, ~30 MB, pure-numpy, offline), prefetch the model, write `.rag/config.json`. Idempotent.
- `new-wiki.sh` runs `rag-setup.sh` + an initial `rag-build.sh` automatically (skip with `--no-rag`), so *clone engine → generate vault → recall works* with **no server, no GPU, nothing external** after one install. Non-fatal if pip/network is restricted.
- `bin/rag_embed.py` — one shared embedding backend for build + query: in-process `local` (model2vec / fastembed / sentence-transformers, auto-detected) plus `ollama` / `openai` endpoints. Config precedence: env > `.rag/config.json` > default. Default backend is now **local**, not an endpoint.
- `rag-build.sh` / `recall.sh` use the vault's `.rag/venv` python and the shared module; batch-embed per file.
- CI: `py_compile bin/*.py`; scaffolder smoke test runs `--no-rag` (stays hermetic).

## [1.1.0] — 2026-07-15

Additive — adopt with `bin/adopt.sh`; no migration.

### Added — semantic recall (optional RAG layer)
- `bin/rag-build.sh` — chunk every page by `##` heading, embed via a **local** endpoint (default Ollama `nomic-embed-text`; no cloud, no secrets), write a git-ignored, rebuildable `$WIKI/.rag/index.jsonl`. Boundary-filtered; incremental (only changed files re-embed).
- `bin/recall.sh` — embed a query, return nearest chunks as `file:line` pointers into the real pages (`--json` for machine use). Never replaces the markdown.
- `wiki-context` now auto-runs `recall.sh` so the user can **just prompt** without naming pages; `checkpoint` re-runs `rag-build.sh` after distilling, closing the distill→index→recall loop. Both degrade silently if no index / endpoint.
- `scaffold/gitignore.tmpl` ignores `.rag/`.
- All optional: a vault with no embedding endpoint never builds an index and falls back to the index-first map.

## [1.0.0] — 2026-07-14

First tagged release — the V1 framework.

### Node model
- Four lifecycle nodes (`repo`, `project`, `skill`, `memory`) + general knowledge (`entities`, `concepts`, `comparisons`, `queries`) + freeform **`notes/`** (domains via `tags:`, graduates to a structured node) + immutable `raw/`.
- Boundary law: every page carries `boundary: personal|work`; no secrets; content never crosses vaults.

### Skills (in-session only, never a hook)
- `wiki-repo` — ingest/refresh one repo page with git-ref provenance.
- `wiki-context` — session-start context router; runs the engine-version check (step 0).
- `checkpoint` — end-of-session project update + memory distill + native-memory prune + lint.
- `wiki-onboard` — one-time bulk seed of a fresh vault from existing native memory/repos/projects.

### Deterministic tooling (`bin/`, no LLM)
- `new-wiki.sh` (+ `scaffold/`, `scaffold/node-dirs.txt`) — one-command new-vault scaffold.
- `adopt.sh` — ensure a vault has the engine's current node folders (additive; run after a pin bump).
- `engine-version.sh` — report pinned vs latest engine by semver tag; flags MAJOR bumps.
- `lint.sh` — umbrella lint (memory + frontmatter-property + soft-wrap + skills-catalog); run by `checkpoint`.
- `gen-skills-index.sh` · `lint-memory.sh` · `reflow.sh` — catalog generation, memory validation, soft-wrap normalization.

### Conventions
- Soft-wrap: one physical line per paragraph/list item (renders in every Obsidian view; no per-machine setting).
- Wikilink-valued frontmatter (e.g. `repos`) must be a quoted YAML block list.
- Vocabulary: "vault" (the store) and "engine" (the shell); the boundary key is `boundary:`.

### Known gaps (see SCHEMA → Versioning & migration)
- `adopt.sh` is additive-only; a future MAJOR (node removal/rename, schema change) needs a dedicated `bin/migrate-*` + this MAJOR-version signal.
