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
# NOT applied to .worktrees/: a session worktree holds uncommitted, NON-derived work, and
# for a vault under a synced folder the sync may be the only off-machine copy of it until
# the branch integrates. The derived-state argument that justifies .rag/ does not hold there.
#
# Callers:
#   . "$SCRIPT_DIR/sync-exclude-lib.sh"
#   exclude_from_cloud_sync "$WIKI/.rag"
#   remove_rag_conflict_copies "$WIKI/.rag"     # prints one line per file removed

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
