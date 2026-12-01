---
slug: summary-volatility-lint-fails-on-untouched-pages
outcome: open
received: 2026-12-01
---

HANDOFF — engine defect report
slug: summary-volatility-lint-fails-on-untouched-pages
boundary: generic (engine-domain; contains no consumer-private context)

Title: The pre-commit summary-volatility check fails a commit on pages the commit does not touch

Engine version: v3.12.0, the release the pre-commit gate ran. The vault's .engine-version records an older release.
Still live at that release: reproduced on the day of this report by committing 4 staged paths in a session worktree. The gate printed "scope: 4 changed path(s) staged" and then failed.

Observed: the gate failed with "lint: FAILURES above — in: summary volatility". Its "=== summary volatility ===" section listed 47 project pages, each "summary is N words (budget 25)". None of the 47 was among the 4 staged paths, and none of the staged pages was flagged. Other sections in the same run did respect scope: "always-on budget: ok: unchanged in this scope" and "log entries: ok: unchanged in this scope". The hook's closing advice was to rerun under the recorded release, or to commit with --no-verify.

Expected: a commit that touches 4 compliant paths passes. Pre-existing debt elsewhere should be reported but should not block, as the scoped sections already handle it. A check introduced in a release should not make every commit in an existing vault fail until all old pages are migrated.

Reproduction (generic):
  1. In <consumer vault> running v3.12.0, have project pages whose summary: is over 25 words. These are common in vaults written before the check existed.
  2. Edit and stage one compliant page, then git commit.
  -> "lint: FAILURES above — in: summary volatility", listing only pages not in the commit.

Failure shape: fail-closed. Nothing is lost, but every commit is blocked. The only exits the gate offers are --no-verify, or swapping the gate engine through the WIKI_ENGINE override. Both teach bypassing the gate, and an agent's permission classifier may refuse the override as undermining oversight.

Already ruled out: the staged pages themselves. A grep of the gate output shows none of the 4 staged paths flagged.

Suggested fix (HOLD LOOSELY — may be wrong): scope summary volatility to staged paths in the pre-commit run, like the always-on budget and log checks. Keep the vault-wide report for CI or for an explicit lint run. Or ship the check as a warning until an update step offers to migrate the old summaries.

Redactions: the vault name, paths, and page slugs are omitted. The counts (4 staged, 47 flagged, budget 25) are real.

Instruction to engine-dev: reproduce first, then decide the shape. Treat the suggested fix as a hypothesis, not a specification.
