---
name: adopt
description: This skill should be used to set up a wiki vault with the wiki-engine on a machine: a brand new vault, a new laptop, or a second machine where the vault was just cloned. With no vault, it scaffolds one and wires the machine to it. With a vault already cloned, it only wires the machine. Both end in the same place — `WIKI_PATH` in the settings, the always-on CLAUDE.md import, the status line, semantic recall, and the vault's own adoption steps — and both are safe to run again. Then it hands a new vault to `onboard` for its first content. Triggers: "set up a wiki vault on this laptop", "stand up a brand new vault", "adopt the wiki engine", "bootstrap the wiki engine", "I cloned my vault, wire this machine up for it", "is it safe to run the vault setup again". Distinct from `onboard` (fills an empty vault from what is on the machine), from `update` (a setup that works already, for a newer engine release), from `machine-config:restore` (rebuilds Claude Code settings from a snapshot, not a vault), and from `distill` (keeps the content current). NOT for a machine that also holds a vault of the other boundary, unless the global wiring is left out. In-session and interactive — never from a lifecycle hook.
status: active
summary: "idempotent: scaffold a new vault OR wire an already-cloned one, then seed — safe to re-run."
updated: 2026-12-31
---

# Set up a vault on this machine

Bring the machine to a working vault from whatever state it is in. Every wiring step only adds, so running this again is safe.

This skill comes with the `wiki-engine` plugin. On a machine without it, the user runs two commands and restarts Claude Code:

```sh
claude plugin marketplace add pleejr/wiki-engine
claude plugin install wiki-engine@wiki-engine --scope user
```

Hooks and skills come with the plugin. Nothing is linked or hooked by hand. Below, `ENGINE="${CLAUDE_SKILL_DIR}/../.."`.

## Before anything: the boundary

- **A vault is `personal` or `work`, and holds only matching material.** Work data never goes into a personal vault, or the other way round.
- **No secret goes on a page:** no key, token, or credential.
- **Does the machine hold only one boundary?** The `--wire-*` flags point `WIKI_PATH` and the CLAUDE.md import at one vault for every session. **Never use them on a machine that also holds the other boundary's vault.** Scaffold without them there, and activate each vault per directory.

## 1. See what is there

| State | Go to |
|---|---|
| no vault folder | step 2, then 3a |
| the vault is cloned | 3b |
| cloned and wired | the check in 3b says `already converged`. Nothing to do. Run it with all three `--wire-*` flags, since it looks only at what they name |

## 2. Agree on the plan (new vault)

Propose defaults from `git config user.email` and `user.name`, and ask for the rest: the boundary, the path (default `~/Documents/repos/<name>`), the name, the git email and name, and the remote. The remote is an `OWNER/NAME` for `gh` to create, with its visibility, or an existing URL.

**Repeat the whole plan, and get a yes before anything is written.**

## 3a. No vault: scaffold and wire

```sh
"$ENGINE"/bin/new-wiki.sh --path <path> --name <name> --boundary <b> \
  --email <email> --git-name <name> \
  --wire-env --wire-claude-md --wire-statusline \
  --create-remote <OWNER/NAME> --visibility <private|public|internal>
```

- **For an existing remote,** use `--remote <url>` in place of `--create-remote`. For none, leave out both.
- It creates the repository, records this engine's release in `.engine-version`, fills in the templates, and wires the machine. It refuses a path that exists. An existing `WIKI_PATH`, import, or foreign status line stays as it is.

## 3b. Vault cloned: wire only

```sh
"$ENGINE"/bin/wire-machine.sh --wiki <path> --wire-env --wire-claude-md --wire-statusline --check
```

Show the user what it would change, and run it again without `--check`. It also sets up recall in `.rag`, and runs the vault's adoption steps.

**If it reports an `engine/` submodule,** the vault is from engine 1.x. Do the CHANGELOG's 2.0.0 migration first.

## 4. Point this session at the vault

The settings apply from the next session. For this one, `export WIKI_PATH=<path>`, and give `--wiki <path>` to each script. Then `"$ENGINE"/bin/doctor.sh --wiki <path>` must report nothing broken. If it reports a newer release, that is a job for `update`.

If the user has other skill plugins, they install those in the same way. There is nothing to clone or link.

## 5. Fill a new vault

Run `onboard` now, in this session. It decides what to bring in. **Skip it for a cloned vault,** which has its content.

## 6. Report

Say what was created and wired, and that the vault is live from the next session on.

**In-session, on demand; never from a lifecycle hook** (engine `CLAUDE.md`, Hard safety rule).
