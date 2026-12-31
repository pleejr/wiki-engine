---
name: onboard
description: This skill should be used once, to fill a new or nearly empty wiki vault from what already exists on the machine — it distills Claude Code's native memories into curated `memory/` notes, has `ingest` create a page for each repo in active use, stubs project pages for work in flight, and regenerates the skills catalog. It proposes a short list first and asks before creating many pages or removing any native memory. Triggers: "seed my new vault", "fill the empty vault", "onboard this vault", "import my Claude memories into the wiki", "do the first fill of the vault", "stub my projects in the new vault". Distinct from `adopt` (scaffolds the vault and wires the machine — this comes after it), from `distill` (records one session in a vault that is in use), and from `ingest` (one repo page). NOT for a vault with substantial content, and NOT for onboarding people. In-session, on demand — never from a lifecycle hook.
status: active
summary: seed a freshly-scaffolded vault from existing memories, repos, and skills.
updated: 2026-12-31
---

# Fill a new vault from what already exists

Run this once, right after the vault is set up. **Bring in a few pages that matter, not everything.** If the vault already has real content, use `distill` and `ingest` instead.

**Vault**: `$WIKI_PATH`, which must be set. **Where to write:** if the vault refuses commits in its main checkout, work in a session worktree, as `distill` steps 0 and 4 describe, and give the scripts below `--wiki "$WORK"`. Without it they read and change the main checkout.

## Before anything: the boundary

- **Read the vault's `boundary` in its `CLAUDE.md`, and import only what matches.** Work data never goes into a personal vault, or the other way round. Moving something across is a deliberate export by hand.
- **No secret goes on a page:** no key, token, or credential.

## 1. Look, then propose

Look through the sources below, and show the user a short list: memories to distill, repos to ingest, and projects to stub. **Ask before creating many pages.**

## 2. Memories

1. Read `${CLAUDE_CONFIG_DIR:-~/.claude}/projects/*/memory/*.md`, with each `MEMORY.md`, and the preferences in `${CLAUDE_CONFIG_DIR:-~/.claude}/CLAUDE.md`.
2. **Keep what lasts, and leave out what was passing.** Write each as a note in `memory/` with a `type` (`preference`, `decision`, `lesson`, or `memory`), the full frontmatter (`title, created, updated, type, status, tags, sources, boundary`), and at least two `[[wikilinks]]`.
3. **Guidance that every session must load** goes into the vault's `CLAUDE.md`, and not into a note.
4. **Then remove the native copy,** with its line in `MEMORY.md`, so that the vault is the only authority. **Never remove anything that is not in the vault yet, and ask before removing.**

## 3. Repos

For each repo in active use, run `ingest`, one at a time. Do not write these pages by hand.

## 4. Projects

For work in flight, stub `projects/<slug>.md` (`type: project`, `status: active` or `paused`, `repos: [[…]]`) with Goal, Linked repos, Key decisions, Current state, and Next steps. Link it to its repo pages.

## 5. Skills

The engine's own skills come with the plugin. Look at `${CLAUDE_CONFIG_DIR:-~/.claude}/skills/*` and the installed plugins. Name any skill of the user's own that would be worth proposing to the engine, and do not copy it into the vault. Then regenerate the catalog:

```sh
"${CLAUDE_SKILL_DIR}"/../../bin/gen-skills-index.sh --wiki <the vault, or "$WORK">
```

## 6. Finish

Add the new pages to `index.md`, run `"${CLAUDE_SKILL_DIR}"/../../bin/lint.sh --wiki <the same>` and fix what fails, and add a dated line to `log.md` that sums up what came in.

**In-session, on demand; never from a lifecycle hook** (engine `CLAUDE.md`, Hard safety rule).
