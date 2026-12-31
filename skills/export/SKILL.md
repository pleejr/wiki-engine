---
name: export
description: This skill should be used to move or copy pages (memory notes, projects, comparisons, and repo pages) from one wiki vault to another vault on a different machine that never shares a checkout with it, such as from a work vault to a personal one. The pages travel as text that the user copies and pastes, one block for each page, with a sha256 for each. The originals are removed only after a receipt from the other side matches, and links to them become tombstones. Use it on either side: to export, to import a pasted block, or to finalize with a receipt. Triggers: "move this note to my personal vault", "migrate these pages to the other vault", "export this for my personal wiki", "import this crossover block", "finalize the crossover", "here is the receipt", "crossover". Distinct from `adopt` (sets up a vault), from `distill` (records a session in one vault), and from `propose` (sends a new engine idea upstream, not a page). NOT for one vault on two machines (that is git), and NOT for an external repo (`ingest`).
status: active
summary: "migrate vault items to a vault on another machine over copy-paste — one block per page — with sha256-verified soft-delete + tombstone sweep."
updated: 2026-12-31
---

# Move pages to a vault on another machine

The two vaults never share a computer, so the pages travel as pasted text, and a paste can lose lines. **Nothing is deleted until a receipt from the other side matches what was sent.** `crossover.sh` does the transport. You decide what moves, and guide the user through the pastes.

```
origin        crossover.sh export     prints blocks               nothing is deleted
                 ↓ the user pastes each block on the other machine
destination   crossover.sh import     writes the pages, prints a receipt
                 ↓ the user pastes the receipt back
origin        crossover.sh finalize   removes the pages, only if the receipt matches
```

You need `$WIKI_PATH`, the vault on this machine. **Where to write:** if the vault refuses commits in its main checkout, work in a session worktree, as `distill` steps 0 and 4 describe, and pass that worktree as `--vault`. Commit the `.crossover/` ledgers after each step, since the next one reads them.

## 1. Decide what moves

Read each page, and put it in one group:

- **Move:** only the destination needs it. The origin's page is removed at the end.
- **Copy:** the origin still works with it. Export it with `--copy`, and `finalize` refuses to delete it.
- **Stay:** the origin runs on it: its `CLAUDE.md`, its index and log, and pages about its own repos.

**In doubt, copy.** An extra copy is cheap, and a wrong deletion is not. **Confirm the groups with the user before you export a move.** Keep linked pages in one batch where you can.

## 2. Export, at the origin

```bash
"${CLAUDE_SKILL_DIR}"/../../bin/crossover.sh export --vault "$WIKI_PATH" --batch <id> \
  memory/lesson-foo.md comparisons/bar.md
```

- **Choose an `<id>` that stays the same,** such as `2026-07-23-engine-knowledge`. Copies go in a batch of their own, with `--copy`.
- **It scans for secrets, and stops at one.** It names only the file, so read that page. Use `--reviewed` only when what it found is a false alarm.
- It writes `.crossover/<id>.outbound`, and prints one block for each page, from `##CROSSOVER v1 EXPORT` to `##END`.

**Give the user one block at a time, and never join them.** Pastes lose text by their total size: blocks of several pages lost some, and blocks of one page did not. `--bundle` makes a single block, for a small batch or for a script.

**To send one block again,** give the same list of paths, so that the batch keeps its identity, and `--copy` again if it was a copy:

```bash
"${CLAUDE_SKILL_DIR}"/../../bin/crossover.sh export --vault "$WIKI_PATH" --batch <id> --block 2 \
  memory/lesson-foo.md comparisons/bar.md
```

## 3. Import, at the destination

```bash
"${CLAUDE_SKILL_DIR}"/../../bin/crossover.sh import --vault "$WIKI_PATH" < <pasted block>
```

Run it once for each block, in any order, and in several sessions if need be. A block that is pasted twice does no harm. It checks each hash, writes the page to the same path, and sets `boundary:` to what this vault declares in its `CLAUDE.md`. If the vault declares none, it leaves the field alone, so set it by hand.

Each run prints a receipt for the whole batch:

| Receipt | Do |
|---|---|
| `status all-verified` | give this one to the user, for the origin |
| `missing` or `hash-mismatch` | ask the origin for only those blocks (`--block N`), and import them. The rest stays verified, except a page that was edited since: that one needs its new block, with `--overwrite` |
| `write-failed` | the page could not be written here. Fix the cause, such as a read-only folder, and import that block again, in the same way |
| `exists-skipped` | a different page is already at that path. Compare the two, and ask the user. `--overwrite` replaces the page here |

**Never hand back a receipt that says `incomplete`.**

Then do what the script leaves to you: add the pages to `index.md`, add a line to `log.md`, and fix or stub each `[[link]]` to a page that stayed behind.

## 4. Finalize, at the origin

**Ask the user before you run this on a move.** It removes the pages:

```bash
"${CLAUDE_SKILL_DIR}"/../../bin/crossover.sh finalize --vault "$WIKI_PATH" --batch <id> < <pasted receipt>
```

- **If the receipt matches,** it removes the files, turns each `[[slug]]` that points to them into `slug (migrated -> <dest>, <date>)`, and records `.crossover/<id>.finalized`.
- **If it does not match,** it removes nothing. The item lines in the receipt show which page is missing or differs. Send that block again, import it, and use the new receipt.
- **If a page was edited after its export,** it also removes nothing, because the other side has the older text. It names each such page. Export again **with the same full list of paths**, import the blocks of those pages with `--overwrite`, and use the new receipt. A list with only that page would shrink the batch, and leave the others behind.

**Commit the removals and the tombstones by the vault's normal route.** The pages stay in git history, which is how to get one back. **Never rewrite history to purge them.**

## Rules

- **An interrupted move is safe to continue.** The `.crossover/` ledgers hold the state of each batch.
- A new page that belongs to the other vault is written there, not here.
- In-session and on demand; never from a lifecycle hook (engine `CLAUDE.md`, Hard safety rule).
