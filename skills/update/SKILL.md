---
name: update
description: This skill should be used to bring the wiki-engine up to date on THIS machine and in its vault — it reports the running release against the latest, offers the plugin update and records the new release in the vault once the user agrees, and converges the machine's wiring. Run it when the session banner says that the engine is stale, or at any time to check. Triggers: "/update", "catch up the engine", "am I on the latest engine", "converge this machine", "update the engine", "update the wiki engine", "the banner says the engine is stale". Distinct from `adopt` (first setup on a machine), from `distill` (the vault's content), from `release` (cuts an engine release), and from the `plugin-updates` plugin (reports any installed plugin that is behind) — this covers the engine only, with the vault's own record of its release. NOT for a repo page that is stale (`ingest`), and NOT for other plugins.
status: active
summary: engine-only catch-up — report freshness, offer the plugin update and record the release in the vault, converge wiring.
updated: 2026-12-31
---

# Bring the engine up to date

The engine is the `wiki-engine` plugin. The vault records the release that it needs in `.engine-version`, and its CI checks out that release. This skill moves both. It needs `$WIKI_PATH`, runs only the engine's own scripts, and never starts `claude`. **It never touches another plugin.**

## 1. Report

```sh
"${CLAUDE_SKILL_DIR}"/../../bin/doctor.sh
```

It compares the running release with the latest tag, and checks the recall dependencies and the embedding model. It changes nothing. Exit 1 means that something is behind, and exit 2 that it could not check, for example offline.

## 2. Update, if the user agrees

If a newer release exists, **ask first**. One yes covers the plugin update and `update.sh`.

1. **Run the command from the `to update:` line, up to `, then update.sh`, exactly as printed.** Do not write it from memory. On a machine whose marketplace is a local folder, it starts with a `git pull`. Without that, the plugin command answers `already at the latest version` for ever.
2. **If it fails,** show the error and stop. A clone with local changes, a clone that has diverged, and no network are the usual reasons.
3. **In this same session,** record the release in the vault:

   ```sh
   "${CLAUDE_SKILL_DIR}"/../../bin/update.sh
   ```

This session still runs the old release, so the script hands over to the new one, and says `continuing with vX.Y.Z`. It writes `.engine-version`, runs adoption, brings the recall environment up to date, updates the engine's own repo page, and regenerates the skills catalog. It stages all that and commits nothing.

| It says | Do |
|---|---|
| a command to run from a worktree | the vault refuses commits in its main checkout. Run that command |
| a MAJOR difference | stop. The CHANGELOG describes a migration that the user has to review |
| it recorded the OLD release | it could not read the plugin registry. The user restarts, and you run it again |

**Then remind the user** to read the CHANGELOG, to commit, and to **restart Claude Code**. Only a new session loads the new skills and hooks.

## 3. Converge the wiring

```sh
"${CLAUDE_SKILL_DIR}"/../../bin/wire-machine.sh --wiki "$WIKI_PATH" --check
```

If changes are pending, run it without `--check`. It only adds, so it needs no question. It also checks that the plugin is enabled and that the vault is on 2.x, sets up recall, and runs adoption. `--wire-env`, `--wire-claude-md`, and `--wire-statusline` are checked only when they are given.

## 4. Report

Say what changed: the release, `.engine-version`, and the wiring. The session's content is a job for `distill`.
