---
name: verify
description: This skill should be used to run a verification pass on the vault's repo pages — to confirm that a page is CORRECT against the repo at its recorded sha, fix what is wrong on the page and in the repo it came from, and stamp the `verified:` signal. Load it first, before you search for the page. A page can be fresh and still wrong, since freshness only proves that nothing changed since ingest. Triggers: "run a verification pass", "verify the <X> repo page", "verify the repo pages", "drain the verify queue", "confirm this page is still accurate", "is what this page says about the repo right", or after `verify-status.sh` or `upkeep.sh` lists pages that are unverified or verified-stale. Distinct from `ingest` (refreshes a page whose repo has MOVED), from `distill` (records a session), and from `verify-the-change-is-in-effect` (reads a deployed change back). NOT for project, memory, or concept pages.
status: active
summary: verification pass — confirm a repo page correct against its sha, fix drift at the source, stamp verified.
updated: 2026-12-31
---

# Confirm that repo pages are right

A page is *fresh* when its `sources.sha` still matches the repo. That proves only that nothing has changed since it was written, and not that it was ever right. This pass reads the repo, corrects the page, and records who confirmed it, and when.

**It covers `repos/` pages only,** since they have a sha to check against. Another page may carry a `verified:` block, but it is never queued.

**You need** `$WIKI_PATH`, and a local clone of the repo, by default in `$UPKEEP_REPOS_ROOT`, or beside the vault if that is not set. **Where to write:** if the vault refuses commits in its main checkout, work in a session worktree, as `distill` steps 0 and 4 describe.

## 1. Find the work

One page if the user names it, and otherwise the whole list:

```sh
"${CLAUDE_SKILL_DIR}"/../../bin/verify-status.sh --todo
```

## 2. Check the sha

Compare the page's `sources.sha` with `git -C <clone> rev-parse --short HEAD`.

- **It has moved:** run `ingest` first, and verify the refreshed page.
- **It matches:** verify at that sha.

## 3. Read the page, and then the repo

Check every claim that can be checked: folders and paths, versions, commands, counts, config keys, names of groups, apps, and roles, and interfaces. Read the README, the manifests, and the folders that the page describes, and look deeper where it is needed. Do not print whole files.

## 4. Fix what is wrong, and fix the source

- **Correct the page.** `sources.sha` stays as it is, since only an ingest of newer content moves it.
- **If the error came from the repo,** such as a wrong README, open a pull request there too. Otherwise the next `ingest` brings the same error back. **Ask first if the repo is not the user's own.**

## 5. Stamp it

**Only after you have really confirmed it:**

```yaml
verified:
  date: <today>
  by: <human-id | claude>    # whoever confirmed it
  against: <sources.sha>     # must be equal to sources.sha, or it reads as stale
```

- **A stamp without a check is worse than none:** it passes a guess off as evidence. If you cannot confirm the page, leave it unverified, and say so.
- **A later ingest moves the sha, and the stamp then reads as stale.** That is intended. Do not work around it.

## 6. Close

```sh
"${CLAUDE_SKILL_DIR}"/../../bin/verify-status.sh --wiki <the vault, or "$WORK">   # the page now shows a check mark
"${CLAUDE_SKILL_DIR}"/../../bin/upkeep.sh done verify:<slug>   # if the item came from the upkeep queue
"${CLAUDE_SKILL_DIR}"/../../bin/lint.sh --wiki <the same>
```

**In a session worktree, `--wiki "$WORK"` is needed.** Without it both read the main checkout, which has no stamp yet. The upkeep queue is always in the main checkout.

Commit the page with a line in `log.md` that says **what was checked and what was fixed**, with a link to any pull request on the source.
