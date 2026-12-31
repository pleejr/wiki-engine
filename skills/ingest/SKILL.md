---
name: ingest
description: This skill should be used to create or refresh the wiki vault's page for ONE repository ($WIKI_PATH/repos/<name>.md), with the git ref and sha that it was written from. Use it to document a repo in the vault, and whenever a repo page is stale, its recorded ref or sha is behind the repo, or someone asks to refresh it or bring it up to date. Load it first, before you search for the page or the repo. It reads the README, the manifests, and the structure, and writes a map of the repo, not a transcript. Triggers: "ingest this repo", "document this repository in the vault", "create a repo page", "the repo page is stale", "refresh the page for <repo>", "the recorded sha is behind HEAD". Distinct from `verify` (confirms that a page is right at the sha it already has), from `wiki-context` (only reads pages, and never refreshes one), and from `onboard` (first fill of an empty vault, which calls this). One repo per run, with no synthesis across repos. NOT for writing the repo's own README.
status: active
summary: ingest/refresh one repo's wiki page with git-ref provenance.
updated: 2026-12-31
---

# Write one repo's page

Write or refresh `$WIKI_PATH/repos/<name>.md`, so that a session can load a repo's context without working it out again. **One repo per run,** and never a synthesis across repos.

**You need** `$WIKI_PATH`, and the repo's path, by default the current one. **Where to write:** if the vault refuses commits in its main checkout, work in a session worktree, as `distill` steps 0 and 4 describe.

## 1. Read where the repo stands

```sh
git -C <repo> describe --tags --abbrev=0     # ref: the latest release tag. It fails if there is none
git -C <repo> rev-parse --short HEAD         # sha
```

**`ref` is the plain tag.** Never record the longer form `vX.Y.Z-<N>-g<sha>`: it can never match a tag, so the page would read as stale for ever, and `lint.sh` rejects it. For a repo without tags, `ref` is the sha.

**If a page exists and both values match,** report "fresh, no change", and stop.

## 2. Read the repo

Find out what it is for, its stack, its entry points and main modules, its interfaces (APIs, and Terraform inputs and outputs), and how a new consumer uses it. Read the README, the manifests, and the top-level structure, and look deeper only where it is needed. Do not print whole files.

## 3. Write the page

```yaml
title: <name>
created: <existing, or today>
updated: <today>
type: repo
tags: [repo, ...]
sources:
  - repo: <name>
    ref: <the tag, or the sha>
    sha: <sha>
    ingested: <today>
boundary: <the value that this vault declares in its CLAUDE.md>
```

- **Sections:** Purpose, Stack, Structure and entry points, Interfaces, How to extend or integrate, and Gotchas.
- **At least two `[[wikilinks]]`,** to related repos or concepts.
- **Read the boundary in the vault's own `CLAUDE.md`.** Never assume it.
- **No secret goes on the page:** no `.env` value, key, or token.
- **On a refresh, leave a `verified:` block as it is.** The new sha makes it read as stale, which is right until someone checks the page again with `verify`.

## 4. Update the map, and report

Add or refresh the page's line in `index.md`, and add a dated line to `log.md`. Report what changed, with the new `ref` and `sha`.

**In-session, on demand; never from a lifecycle hook** (engine `CLAUDE.md`, Hard safety rule). A run that someone starts on purpose, such as a scheduled refresh, is fine within that rule's guards.
