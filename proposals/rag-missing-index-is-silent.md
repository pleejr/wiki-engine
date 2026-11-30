---
slug: rag-missing-index-is-silent
outcome: accepted
reason: "Reproduced at v3.10.2: the hook exits at its index guard before logging, distill-finish skips the rebuild silently, and the preflight says nothing. Built as suggested: the preflight prints one recall: off line naming rag-setup.sh or rag-build.sh by which piece is missing, with the first-build duration note, and distill-finish names the skipped rebuild. Both are informational, not an ACTION or a close blocker. Added: RAG_RECALL_HOOK=0 silences both, so a vault deliberately kept without recall is not told every session. The line goes to the assistant context, not the user banner or status line, which show only what needs action. Shipped in v3.10.3."
received: 2026-11-30
---

HANDOFF — engine defect report
slug: rag-missing-index-is-silent
boundary: generic (engine-domain; contains no consumer-private context)

Title: A vault with no .rag index loses semantic recall with no signal anywhere

Engine version: v3.10.2
Still live at that release: reproduced on a vault running v3.10.2 — no .rag/ directory
existed; recall-hook.sh produced no output and no log line; the session banner showed
only the engine version lines; doctor.sh reported "rag deps: not provisioned".

Observed: After a vault was freshly cloned on a machine, .rag/ (git-ignored) did not
exist. For about seven days:
  - recall-hook.sh exited 0 silently on every prompt (its guard
    `[ -f "$WIKI/.rag/index.jsonl" ] || exit 0` runs before the log line is written,
    so recall-hook.log never existed either).
  - distill-finish.sh skipped the index rebuild because its rebuild block is guarded by
    `[ -f "$CANON/.rag/index.jsonl" ]`, and printed nothing about it.
  - session-preflight.sh / the session banner reported nothing about recall.
  - doctor.sh did know: "not provisioned (no .rag/venv) — run rag-setup.sh ...".
The only visible symptom was that session close got noticeably faster (no rag-build
pass), which the operator read as an improvement rather than a regression.

Expected: A vault that has opted into recall (WIKI_PATH set, recall hook installed by the
plugin) but has no index should say so once per session, and the distill verdict should
name the skipped rebuild. The doctor.sh check already computes the right fact; the
preflight banner and distill-finish just do not surface it.

Reproduction (generic):
  1. Clone <consumer vault> fresh (or rm -rf <vault>/.rag) on a machine with the plugin.
  2. Start a session with WIKI_PATH=<vault>; send a prompt of 4+ words on a vault topic.
  3. Run distill-finish.sh at session end.
  -> no recall pointers, no <vault>/.rag/recall-hook.log, banner silent, distill output
     has no recall line; doctor.sh alone prints "not provisioned".

Failure shape: fail-open — the recall feature is off while every surface looks healthy.

Already ruled out:
  - Not a hook-wiring problem: the plugin's hooks.json registers recall-hook.sh on
    UserPromptSubmit and it runs; it exits at the index guard.
  - Not a model/venv failure: rag-setup.sh + rag-build.sh succeed on the same machine
    (6101 chunks x 768 dims, first full build 23m38s CPU wall time), after which the
    hook returns pointers in ~1s and logs "ok".

Suggested fix (HOLD LOOSELY — may be wrong):
  - session-preflight.sh emits a one-line fragment such as
    "recall: not provisioned — run rag-setup.sh && rag-build.sh" when WIKI_PATH is a
    vault without .rag/index.jsonl (reuse doctor.sh's rag-deps check).
  - distill-finish.sh, when the index is absent, prints a line naming the skipped
    rebuild instead of skipping silently (not a NOT SAFE TO CLOSE item — recall is
    optional — just visible).
  - Optional: a "first full build may take tens of minutes on CPU" note in the
    preflight hint, so the operator runs it in the background.
  Checked against Expected: both changes surface exactly the fact doctor.sh already
  computes, once per session and once per close; nothing makes recall mandatory.

Redactions: the vault name, machine name, absolute paths and the date of the clone are
replaced with <consumer vault>, <vault> and "a fresh clone"; durations and counts are real.

Instruction to engine-dev: reproduce first, then decide the shape. Treat the
suggested fix as a hypothesis, not a specification.
