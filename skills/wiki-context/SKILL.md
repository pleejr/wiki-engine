---
name: wiki-context
description: This skill should be used to load what the wiki vault ($WIKI_PATH) already knows about the task at hand — index first, only the pages that matter, with a freshness check on repo pages. Use it at the start of a work session, or whenever a repo, a project, an earlier decision, or a recorded preference comes up. It also claims the project so that two sessions do not repeat each other's work, and proposes notes from sessions that were captured but never distilled. Triggers: "load the vault context", "what does my vault say about", "what do we know about this repo", "did we already decide this", "check the wiki for", "what are my recorded preferences", "pull in the context for this project". Distinct from `ingest` (writes or refreshes one repo page), `verify` (checks that a page is right), and `distill` (records what this session made). NOT for searching code or the web. Never loads the whole wiki.
status: active
summary: index-first, lazy context router with repo freshness check.
updated: 2026-12-31
---

# Load just enough context

**Never load the whole wiki, and do not preload repos.** Read from `$WIKI_PATH` itself, which must be set. Reading needs no worktree, and a slightly old copy is fine.

If the session banner says that the engine is stale, that is a job for `update`. Do not check it here.

## 1. Find the pages

1. **Read `$WIKI_PATH/index.md`,** the map, and the last entries of `log.md` if they help. **The map decides what exists.**
2. **Add what recall finds.** Most prompts already carry a `Vault recall` block. Use it. Otherwise, if `$WIKI_PATH/.rag/index.jsonl` exists:

   ```sh
   "${CLAUDE_SKILL_DIR}"/../../bin/recall.sh --json "<the user's task>"
   ```

   It finds pages by meaning, so "cooling" finds a note that says only "thermals". If it fails, or there is no index, go on without it and say nothing.
3. **Choose:** the recall hits, and the `[[links]]` from the map that fit the task. Few is better than many.

## 2. Check repo pages before relying on them

| The page's `sources` | Compare |
|---|---|
| `ref` is a tag | `ref` with `git -C <repo> describe --tags --abbrev=0` |
| no tag, so `ref` equals `sha` | `sha` with `git -C <repo> rev-parse --short HEAD` |

**If they differ, run `ingest` on that repo,** and use the new page. Project and memory pages have no such signal. Use them as they are.

## 3. Load them, and claim the project

Read the pages, and go on with the task. If one of them is a project page:

```sh
"${CLAUDE_SKILL_DIR}"/../../bin/vault-worktree.sh claim <project-slug>
```

**If it names another session on the same project, tell the user, and let them decide.** It blocks nothing. Edits in the vault would show up as merge conflicts, but two sessions that investigate the same thing, or run commands on the same outside system, would not notice each other. Run `claim` without a slug to list all claims. One marked `STALE` has been quiet for two hours, so its session may have ended.

## 4. Offer what was captured but never distilled

If `$WIKI_PATH/raw/sessions/` has entries newer than the last line of `log.md`, skim them, and **propose** what will last: a `decision`, `lesson`, or `preference` note, or an update to a project page. With nothing new, say nothing.

- **Ask before writing or pruning anything.** This is the user's decision, so it is never automated. Write a note as `distill` does, in a session worktree if the vault refuses commits in its main checkout.
- **Drop anything sensitive,** and keep to the vault's boundary.
- An entry may name a `Transcript: <path>`. You may open it for detail. **It is raw, and may hold secrets: never copy it in bulk,** and bring over only distilled facts.
- Once a note is in the vault, the entries behind it may be pruned, if the user agrees.

**In-session, on demand; never from a lifecycle hook** (engine `CLAUDE.md`, Hard safety rule). Only the capture itself (`rag-capture.sh`) runs from one.
