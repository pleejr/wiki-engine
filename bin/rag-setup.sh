#!/usr/bin/env bash
# rag-setup.sh — provision a vault's self-contained embedding runtime for semantic
# recall. Creates a git-ignored venv at $WIKI/.rag/venv, installs a CPU embedder,
# prefetches the model, and writes $WIKI/.rag/config.json. Idempotent.
#
# This is what makes RAG a packaged, works-out-of-the-box feature: clone the engine,
# run new-wiki.sh (which calls this), and recall works with no server, no GPU, and
# nothing external after the one-time install. Needs Python 3.12–3.14 + pip + one model
# download; fully offline thereafter — and if the default python3 is out of that range,
# it auto-selects an in-range interpreter from PATH/pyenv (else use the model2vec
# fallback below). Runs a small CPU model, never `claude` — see [[lesson-no-claude-in-hooks]].
#
# Config:
#   RAG_REQUIREMENTS pinned deps file  (default: engine scaffold/rag-requirements.txt)
#   RAG_PIP_PKG      override: install this package instead of the pinned file (unpinned)
#   RAG_LOCAL_MODEL  model to prefetch           (default: BAAI/bge-base-en-v1.5)
#   RAG_MODEL_CACHE  where model weights live    (default: ${XDG_CACHE_HOME:-~/.cache}/wiki-engine/models)
#
# The cache is machine-global and durable on purpose. Left alone, fastembed stores
# weights under tempfile.gettempdir(), which the OS reaps on its own schedule while
# the venv survives — so recall later fails on a missing model and the only recovery
# is a re-download. Set RAG_MODEL_CACHE to keep weights vault-local instead. The
# resolved path is recorded in .rag/config.json and reported by doctor.sh.
#
# Default is fastembed + bge-base (contextual, 768-dim, quantized ONNX ~210MB, CPU,
# offline) — the best-quality-within-reason local retriever. Lighter alt:
# RAG_PIP_PKG=model2vec RAG_LOCAL_MODEL=minishlab/potion-base-8M (~30MB, static).
# Heavier: RAG_LOCAL_MODEL=BAAI/bge-large-en-v1.5 (~1.2GB, slower on CPU).
#
# Usage:
#   rag-setup.sh                provision $WIKI_PATH
#   rag-setup.sh --wiki DIR     target DIR
#   rag-setup.sh --force        recreate the venv from scratch
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WIKI="${WIKI_PATH:-}"
FORCE=0
while [ $# -gt 0 ]; do
  case "$1" in
    --wiki)  WIKI="$2"; shift 2;;
    --force) FORCE=1; shift;;
    -h|--help) grep '^#' "$0" | sed 's/^# \{0,1\}//'; exit 0;;
    *) echo "unknown arg: $1" >&2; exit 1;;
  esac
done

[ -n "$WIKI" ] || { echo "error: set \$WIKI_PATH or pass --wiki DIR" >&2; exit 1; }
[ -d "$WIKI" ] || { echo "error: no vault at $WIKI" >&2; exit 1; }
command -v python3 >/dev/null 2>&1 || { echo "error: python3 required" >&2; exit 1; }

ENGINE_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
REQ="${RAG_REQUIREMENTS:-$ENGINE_ROOT/scaffold/rag-requirements.txt}"
MODEL="${RAG_LOCAL_MODEL:-BAAI/bge-base-en-v1.5}"
VENV="$WIKI/.rag/venv"
MIN_PY=312 MAX_PY=314   # supported Python range for the pinned bge stack (X*100+Y)

# major*100+minor for an interpreter (0 if it can't run).
pyver() { "$1" -c 'import sys;print(sys.version_info[0]*100+sys.version_info[1])' 2>/dev/null || echo 0; }
in_range() { [ "$1" -ge "$MIN_PY" ] && [ "$1" -le "$MAX_PY" ]; }

# Self-healing interpreter pick for the pinned path: prefer python3 if it's in range,
# else fall back to any in-range interpreter on PATH or under pyenv (does automatically
# what you'd otherwise do by hand when the default python3 is newer than the ceiling).
# Echoes the chosen interpreter, or "" if none in 3.12–MAX is found.
choose_python() {
  local v c p
  v="$(pyver python3)"; if in_range "$v"; then echo python3; return; fi
  for c in python3.14 python3.13 python3.12; do
    command -v "$c" >/dev/null 2>&1 && { v="$(pyver "$c")"; in_range "$v" && { echo "$c"; return; }; }
  done
  if [ -d "$HOME/.pyenv/versions" ]; then
    for p in "$HOME/.pyenv/versions"/*/bin/python; do
      [ -x "$p" ] || continue; v="$(pyver "$p")"; in_range "$v" && { echo "$p"; return; }
    done
  fi
  echo ""
}

# Printed when no usable interpreter / the pinned install fails — turns an opaque abort
# into the actual remedies. Recall is optional, so this is a guided skip, not a crash.
pinned_install_hint() {
  cat >&2 <<EOF
rag-setup: could not provision the pinned bge stack (needs Python 3.12–3.14; this
  machine's python3 is $(python3 -V 2>&1 | awk '{print $2}') and no in-range interpreter was found).
  Remedies:
    • Install/select a Python in 3.12–3.14 (pyenv or Homebrew), then rerun.
    • Or use the lightweight, onnxruntime-free embedder (works on any modern Python):
        RAG_PIP_PKG=model2vec RAG_LOCAL_MODEL=minishlab/potion-base-8M \\
          $ENGINE_ROOT/bin/rag-setup.sh --wiki "$WIKI"
  Semantic recall is optional — the vault's lexical index + link graph work without it.
EOF
}

mkdir -p "$WIKI/.rag"
# Before the venv lands in it: a synced folder would otherwise start uploading it at once.
# shellcheck source=bin/sync-exclude-lib.sh
. "$SCRIPT_DIR/sync-exclude-lib.sh" && exclude_from_cloud_sync "$WIKI/.rag"
[ "$FORCE" -eq 1 ] && rm -rf "$VENV"
if [ ! -x "$VENV/bin/python" ]; then
  # The RAG_PIP_PKG override (e.g. model2vec) runs on any Python — use python3 as-is.
  # The pinned bge path needs 3.12–3.14, so pick an in-range interpreter or guide out.
  if [ -n "${RAG_PIP_PKG:-}" ]; then
    PY=python3
  else
    PY="$(choose_python)"
    [ -n "$PY" ] || { pinned_install_hint; exit 1; }
    [ "$PY" != "python3" ] && echo "rag-setup: default python3 is out of range 3.12–3.14; using $PY ($("$PY" -V 2>&1 | awk '{print $2}'))"
  fi
  echo "rag-setup: creating venv at .rag/venv"
  "$PY" -m venv "$VENV"
fi

# A venv can exist without pip — created with --without-pip, or pip uninstalled from it
# later — and every step below is a pip call, so without this the run dies on the first
# one with `No module named pip`, and update.sh's re-sync fails on every release.
# ensurepip ships with CPython and installs offline, so the repair needs no network.
# It decides "already installed" from pip's METADATA, so a venv that kept pip-*.dist-info
# but lost the pip/ package itself (the shape found on a real vault) is reported as
# satisfied and left broken. Metadata whose package is gone is removed first.
if ! "$VENV/bin/python" -m pip --version >/dev/null 2>&1; then
  echo "rag-setup: .rag/venv has no pip — restoring it with ensurepip"
  site="$("$VENV/bin/python" -c 'import sysconfig; print(sysconfig.get_paths()["purelib"])')"
  if [ -n "$site" ] && [ ! -d "$site/pip" ]; then
    for d in "$site"/pip-*.dist-info; do [ -d "$d" ] && rm -rf "$d"; done
  fi
  "$VENV/bin/python" -m ensurepip --upgrade --default-pip >/dev/null \
    || { echo "error: could not restore pip in .rag/venv — recreate it: $0 --wiki \"$WIKI\" --force" >&2; exit 1; }
fi
"$VENV/bin/python" -m pip install --quiet --upgrade pip
if [ -n "${RAG_PIP_PKG:-}" ]; then
  echo "rag-setup: installing $RAG_PIP_PKG (override — unpinned)"
  # shellcheck disable=SC2086
  "$VENV/bin/python" -m pip install --quiet $RAG_PIP_PKG
elif [ -f "$REQ" ]; then
  echo "rag-setup: installing pinned deps from $(basename "$REQ")"
  if ! "$VENV/bin/python" -m pip install --quiet -r "$REQ"; then pinned_install_hint; exit 1; fi
else
  echo "rag-setup: installing fastembed (no requirements file)"
  "$VENV/bin/python" -m pip install --quiet fastembed
fi

echo "rag-setup: prefetching model $MODEL"
RAG_BINDIR="$SCRIPT_DIR" RAG_EMBED_API=local RAG_LOCAL_MODEL="$MODEL" \
"$VENV/bin/python" - "$WIKI" <<'PY'
import os, sys, json
sys.path.insert(0, os.environ["RAG_BINDIR"])
from rag_embed import Embedder
wiki = sys.argv[1]
# Pass the wiki so the prefetch reads the same .rag/config.json the later build and
# query reads — they are three separate processes, and a cache path resolved in only
# one of them is the same class of bug this pins down.
e = Embedder(wiki)                # loads + downloads the model
dim = len(e.embed(["probe"])[0])
cfg = {"backend": "local", "lib": e.lib, "model": e.model, "dim": dim}
if e.cache:                       # effective path — inspectable, checkable by doctor
    cfg["model_cache"] = e.cache
if e.cache_pin:                   # only record an explicit choice, never the default
    cfg["model_cache_pin"] = e.cache_pin
json.dump(cfg, open(os.path.join(wiki, ".rag", "config.json"), "w"), indent=2)
print("rag-setup: ready — %s via %s (%d-dim). Wrote .rag/config.json" % (e.model, e.lib, dim))
print("rag-setup: model cache %s" % e.cache)
PY

echo "rag-setup: next — $SCRIPT_DIR/rag-build.sh --wiki \"$WIKI\" to index the vault"
