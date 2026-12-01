#!/usr/bin/env bash
# sync-exclude-lib.sh — keep the vault's DERIVED recall state out of cloud file sync.
# SOURCED, never executed. Deterministic; no `claude`.
#
# A vault cloned under a folder macOS syncs (iCloud "Desktop & Documents", or any File
# Provider client such as Dropbox) had its git-ignored .rag/ synced too: a ~100 MB
# index.jsonl, the vectors sidecar and the venv, re-uploaded on every rebuild. A full
# rebuild rewrites the whole file, so the provider saw two versions and left a full-size
# conflict copy beside the live one (`index 2.jsonl`). Recall stayed correct — it reads
# only index.jsonl — so the cost was silent disk and cloud-quota growth.
#
# Everything in .rag/ is rebuildable, so syncing it gains nothing. The exclusion is the
# File Provider attribute `com.apple.fileprovider.ignore#P` = 1 on the directory, which
# iCloud Drive and Dropbox's File Provider build both honour. Apple does not document it;
# if a release stops honouring it the cost returns to what it was, and nothing breaks.
#
# Since 3.13.0 the shared git dir and .worktrees/ are excluded too. Synced, the provider
# wrote `<name> 2` conflict copies inside .git — `refs/heads/wt/<id> 2` among them, a ref
# name git refuses, so every `git fetch` in the vault failed with `bad object` — and 805
# copies of tracked files across a recreated session worktree. 3.12.0 kept .worktrees/
# synced because the sync may be the only off-machine copy of uncommitted session work;
# that trade was reversed deliberately: a corrupting copy is worse than no copy, and the
# remote is the off-machine copy once a session lands. Excluding a folder that was already
# synced may remove it from iCloud, and so from another Mac syncing the same folder.
#
# Callers:
#   . "$SCRIPT_DIR/sync-exclude-lib.sh"
#   exclude_from_cloud_sync "$WIKI/.rag"
#   remove_rag_conflict_copies "$WIKI/.rag"     # prints one line per file removed
#   protect_git_from_cloud_sync "$WIKI" [WT_ROOT]
#   sweep_git_conflict_copies "$WIKI" [--report]   # prints one line per copy; returns 1 if any kept

SYNC_IGNORE_XATTR='com.apple.fileprovider.ignore#P'

# exclude_from_cloud_sync DIR — idempotent, best-effort, never fails the caller. A no-op
# off macOS, where no File Provider exists to honour the attribute.
exclude_from_cloud_sync() {
  local d="$1"
  [ -d "$d" ] || return 0
  [ "$(uname -s 2>/dev/null)" = Darwin ] || return 0
  command -v xattr >/dev/null 2>&1 || return 0
  [ "$(xattr -p "$SYNC_IGNORE_XATTR" "$d" 2>/dev/null)" = 1 ] && return 0
  xattr -w "$SYNC_IGNORE_XATTR" 1 "$d" 2>/dev/null || true
  return 0
}

# remove_rag_conflict_copies DIR — delete sync conflict copies of rag-build's OWN outputs:
# `index N.jsonl` and `vectors N.npz`, N digits only. Every name in that set is a copy of a
# rebuildable file; nothing else in DIR is touched, whatever it is called.
remove_rag_conflict_copies() {
  local d="$1" f b n
  [ -d "$d" ] || return 0
  for f in "$d"/index\ *.jsonl "$d"/vectors\ *.npz; do
    [ -f "$f" ] || continue
    b="${f##*/}"
    case "$b" in
      index\ *.jsonl)  n="${b#index }";   n="${n%.jsonl}";;
      vectors\ *.npz)  n="${b#vectors }"; n="${n%.npz}";;
      *) continue;;
    esac
    case "$n" in ''|*[!0-9]*) continue;; esac
    rm -f "$f" && echo "rag: removed cloud-sync conflict copy .rag/$b (derived; the live file is kept)"
  done
  return 0
}

# protect_git_from_cloud_sync REPO [WT_ROOT] — exclude REPO's shared git dir and its session
# worktree root (default REPO/.worktrees) from cloud sync. Best-effort; never fails the caller.
protect_git_from_cloud_sync() {
  local repo="$1" wtroot="${2:-$1/.worktrees}" gd
  gd="$(git -C "$repo" rev-parse --path-format=absolute --git-common-dir 2>/dev/null)" || return 0
  exclude_from_cloud_sync "$gd"
  exclude_from_cloud_sync "$wtroot"
  return 0
}

# _gcc_reachable REPO SHA — true when SHA is a commit some valid ref already contains.
_gcc_reachable() {
  git -C "$1" cat-file -e "$2^{commit}" 2>/dev/null || return 1
  [ -n "$(git -C "$1" for-each-ref --contains "$2" --count=1 2>/dev/null)" ]
}

# sweep_git_conflict_copies REPO [--report] — find cloud-sync conflict copies (`<name> N`,
# N digits) in REPO's shared git dir, objects/ excepted. Removes only copies that hold no
# data git lacks: index / gitdir / commondir / COMMIT_EDITMSG / FETCH_HEAD copies, and ref
# or HEAD copies that are symbolic or name a commit a valid ref already contains. Every
# other copy (reflogs, a ref naming an unreachable commit, packed-refs) is kept and named
# with its recovery. A copy under refs/ breaks `git fetch` for the whole repository, so a
# kept one is reported as such. --report changes nothing and names every copy.
# Returns 1 when any copy remains (kept, or found under --report), else 0.
sweep_git_conflict_copies() {
  local repo="$1" mode="${2:-}" gd f rel b n line rm_ok why left=0
  gd="$(git -C "$repo" rev-parse --path-format=absolute --git-common-dir 2>/dev/null)" || return 0
  [ -d "$gd" ] || return 0
  while IFS= read -r -d '' f; do
    rel="${f#"$gd"/}"; b="${f##*/}"; n="${b##* }"
    case "$n" in ''|*[!0-9]*) continue;; esac
    if [ "$mode" = --report ]; then
      echo "git: cloud-sync conflict copy .git/$rel"; left=1; continue
    fi
    rm_ok=0; why=""
    case "$rel" in
      index\ *|worktrees/*/index\ *|worktrees/*/gitdir\ *|worktrees/*/commondir\ *|COMMIT_EDITMSG\ *|worktrees/*/COMMIT_EDITMSG\ *|FETCH_HEAD\ *)
        rm_ok=1 ;;
      refs/*|HEAD\ *|ORIG_HEAD\ *|worktrees/*/HEAD\ *|worktrees/*/ORIG_HEAD\ *)
        line="$(head -n1 "$f" 2>/dev/null)"
        case "$line" in
          ref:\ *) rm_ok=1 ;;
          *) if _gcc_reachable "$repo" "$line"; then rm_ok=1
             else why="names ${line:-nothing}, which no ref contains — keep it with: git -C \"$repo\" branch rescued-$(date +%s) $line"; fi ;;
        esac ;;
      *) why="git never reads it; delete it once you have checked it" ;;
    esac
    if [ "$rm_ok" = 1 ] && rm -f "$f"; then
      echo "git: removed cloud-sync conflict copy .git/$rel (git never reads it; its data is held elsewhere)"
    else
      case "$rel" in refs/*) why="$why; while it exists \`git fetch\` fails with 'bad object'" ;; esac
      echo "git: ⚠ kept cloud-sync conflict copy .git/$rel — $why"; left=1
    fi
  done < <(find "$gd" -path "$gd/objects" -prune -o -type f -name '* [0-9]*' -print0 2>/dev/null)
  return "$left"
}

# report_worktree_conflict_copies WT_ROOT — count conflict copies in each session worktree:
# `<stem> N[.ext]` with `<stem>[.ext]` beside it. Report only — a worktree holds the user's
# files, and a name can collide with a real one. One line per worktree that has any.
report_worktree_conflict_copies() {
  local root="$1" wt c
  [ -d "$root" ] || return 0
  for wt in "$root"/*/; do
    [ -d "$wt" ] || continue
    c="$(find "$wt" -name '* [0-9]*' 2>/dev/null | python3 -c '
import os, re, sys
n = 0
for p in sys.stdin.read().splitlines():
    d, b = os.path.split(p)
    m = re.fullmatch(r"(.*) [0-9]+(\.[^. ]+)?", b)
    if m and os.path.lexists(os.path.join(d, m.group(1) + (m.group(2) or ""))):
        n += 1
print(n)' 2>/dev/null)"
    [ "${c:-0}" -gt 0 ] 2>/dev/null && echo "git: ⚠ ${wt%/} holds $c cloud-sync conflict copies of its own files — inspect before any \`git add\`"
  done
  return 0
}
