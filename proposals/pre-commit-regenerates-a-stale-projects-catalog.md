---
slug: pre-commit-regenerates-a-stale-projects-catalog
outcome: open
received: 2026-12-01
---

HANDOFF — engine improvement proposal
slug: pre-commit-regenerates-a-stale-projects-catalog
boundary: generic (engine-domain; contains no consumer-private context)

Title: The vault pre-commit gate refuses a stale projects catalog it could regenerate itself

Problem: The projects catalog in `index.md` is generated from project-page frontmatter by
`gen-projects-index.sh`. When a commit changes a project page (new page, `status:` flip,
`summary:` edit) without regenerating, or when the agent hand-edits the catalog lines, the
consumer's pre-commit hook runs `lint.sh`, whose check 5 calls `gen-projects-index.sh --check`
and fails with `drift: <vault>/index.md projects catalog is stale — run gen-projects-index.sh`.
The fix is always the same mechanical step: `git checkout -- index.md`, regenerate, re-stage,
re-commit. `distill-finish.sh` (v3.10.3) already regenerates a stale catalog at the finish,
but any commit made before the finish — intake, a ticket close, a project start — still hits
the refusal.

Motivating use case (generic): an agent closes a ticket, flips its project page to `done`,
creates two split-out project pages, and appends their catalog lines to `index.md` in the same
script that edits the pages. The commit is refused. One consumer vault has recorded this ten
times in about two weeks across five different skills (intake, ticket start, ticket close,
park, distill), despite a memory note naming the rule; a reminder in skill text has not held.

Proposed shape: make the catalog impossible to get wrong at commit time, rather than a rule the
agent must recall.
  Option A (preferred): the pre-commit path (or `lint.sh --staged` when the staged set touches
  `projects/*.md` or `index.md`) runs `gen-projects-index.sh --wiki <root>` and `git add index.md`
  before linting, printing one line that it did so. A hand edit to the catalog is overwritten
  by the generator, so it can neither land nor block.
  Option B (if hooks must not mutate the index): keep the refusal, but print the exact
  copy-pasteable recovery — `git checkout -- index.md && gen-projects-index.sh --wiki <root> &&
  git add index.md` — so the fix is one paste instead of a re-derivation.

Alternatives considered:
  - More skill-text reminders (intake step 7, jira-style start/close steps): already tried in
    the consumer; recurrences continued.
  - Regenerate only in `distill-finish.sh`: shipped; does not cover commits made earlier.

Acceptance criteria:
  - A commit that adds or changes a `projects/*.md` page without regenerating the catalog lands
    with a correct catalog (A), or is refused with the one-line recovery command (B).
  - A hand-edited catalog line that disagrees with frontmatter is replaced by the generated line,
    never committed.
  - `gen-projects-index.sh --check` still exits 1 on drift for CI, unchanged.
  - The hook never stages any path other than `index.md`.

Instruction to engine-dev: create the project in the engine-dev vault, build it,
ship it in the engine so consumer vaults receive it on their next update.
