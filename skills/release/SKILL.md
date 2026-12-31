---
name: release
description: This skill should be used to cut a wiki-engine release from the engine repository: decide whether the change earns a tag, choose the SemVer level, write the CHANGELOG section, move the four version pins together, merge through CI, push the tag, and confirm that the GitHub Release is live. Vaults install a tag, so a missed pin ships the wrong tree under the new number. Triggers: "release the engine", "cut a release", "tag v3.4.0", "bump the engine version", "bump the version and ship it", "ship and tag this", "publish the new version", "the release workflow didn't run", "is this docs-only or does it get a tag", "is this a patch or a minor". Distinct from `drain` (works through the whole queue, and calls this to ship) and from `update` (moves a machine and its vault to a release that exists). NOT for a change to docs only (it lands untagged under Unreleased), and NOT for the version of a vault or of another plugin.
status: active
summary: cut an engine release — level, CHANGELOG, four pins, CI merge, tag, GitHub Release, verified.
updated: 2026-12-31
---

# Cut one engine release

Vaults receive the engine as a **tag**. A release is real only when the tag, the manifests, the CHANGELOG, and the GitHub Release all name one version.

**Run it** in the engine repository, with `gh` signed in, `main` clean and current, and the change on a branch or merged.

## 1. Does it get a tag?

Only if it touches what a vault runs: `skills/`, `bin/`, `hooks/`, `SCHEMA.md`, `scaffold/`, the router `CLAUDE.md`, or `LICENSE`. **Anything else lands on `main` without a tag,** under `## [Unreleased]`, and goes out with the next release. Then stop here.

## 2. Choose the level

Read the current version from `bin/engine-version.sh --latest-tag`, never from memory.

- **PATCH:** a compatible fix to something that vaults use.
- **MINOR:** an addition, or changed behavior: a skill, a tool, or a setting.
- **MAJOR:** a node removed or renamed, or a changed frontmatter schema. **Ask before you go on.** It needs a migration that the user reviews, and `update.sh` refuses it.

## 3. Write the CHANGELOG section

Add `## [X.Y.Z] — YYYY-MM-DD` above the last release, and move the `[Unreleased]` entries into it.

- **Match the heading at the start of a line** (`^## \[`), never its first occurrence. The file's own introduction names `## [Unreleased]` in a sentence, and an edit there once cut that sentence in half. Print the first headings before you commit.
- **The first line starts with `Patch —`, `Minor —`, or `Major —`, and becomes the release title.** `bin/release-title.sh` cuts it at the first clause, or at 80 characters, so put the summary first. Preview it with `printf '%s' "$section" | bin/release-title.sh`.
- **Pass the text through `bin/reflow.sh`.** Hard-wrapped lines are the usual reason for a red first push.
- Use `### Added`, `### Changed`, and `### Fixed`. For a fix, say how it failed (fail-closed, fail-open, or data-loss), and which CI check is red against the last release.

## 4. Move the four pins together

`bin/lint-docs.sh` fails unless all four name one release:

1. `version` in `.claude-plugin/plugin.json`
2. `version` in `.claude-plugin/marketplace.json`
3. `source.ref` in `.claude-plugin/marketplace.json`, as `vX.Y.Z`
4. the newest `## [X.Y.Z]` heading in `CHANGELOG.md`

**The tag must be on the commit that carries all four.** Vaults install the tree of that tag.

**Bring the docs along in the same release.** A new skill needs its line in `USAGE.md`, `SCHEMA.md`, and the README. A changed script needs its description refreshed.

## 5. Run the checks, and open the pull request

```bash
bin/lint-docs.sh && bin/lint-changelog-tags.sh && bin/lint-proposals.sh
```

- **If `.github/workflows/` changed, parse the file first:** `ruby -ryaml -e 'YAML.load_file(ARGV[0])' <file>`. A file that does not parse gives one failed run with the file's name, and no checks.
- **Stage each path by name,** never with `git add -A`. The subject is `type(scope): summary (X.Y.Z) (#N)`.
- If the work answers a proposal, write `Proposal: <slug>` in the pull request's body.
- **Wait for CI by the status of the run:** `gh run list --branch <branch>`, then `gh run watch`. When `gh pr checks` says "no checks reported", the run has usually not started yet. **Merge only on green.**

## 6. Tag the merged commit

```bash
git switch main && git pull --ff-only
git tag -a vX.Y.Z -m vX.Y.Z
git rev-parse 'vX.Y.Z^{commit}' HEAD      # both lines must be the same
git push origin vX.Y.Z
```

**Compare the two before you push.** A tag on the branch tip misses the squashed commit. **Push one tag at a time.** A push with more than three tags starts no workflow, and reports no error.

## 7. Check that the release is live

```bash
gh run list --workflow release --limit 1        # the workflow ran for this tag
gh release view vX.Y.Z --json name,body | head  # its title and notes come from the CHANGELOG
bin/engine-version.sh --latest-tag              # the newest tag is vX.Y.Z
```

- **Never run `gh release create`.** The workflow skips a release that exists, so yours would keep its bare title. If none appears, start the workflow: `gh workflow run release.yml -f tag=vX.Y.Z`. Running it twice does no harm.
- **If `lint-changelog-tags.sh` fails on a later pull request,** a heading was shipped without its tag. Cut that tag before anything else.

## 8. Hand over to the vault

A release moves no vault by itself. In the consuming vault, run `update` from a session worktree, commit, land it with `distill-finish.sh`, and look at the pages that the release made stale (`verify-status.sh`). For a MAJOR, stop here, for the migration.

## Rules

- **Never move or reuse a published tag, and never force-push `main`.** A bad release gets a new PATCH, since others already have the old one.
- In-session and started by a person; never from a lifecycle hook (engine `CLAUDE.md`, Hard safety rule). It merges, tags, and publishes.
