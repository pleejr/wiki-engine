#!/usr/bin/env bash
# Run by the "workflow file over GitHub's size limit" step of ci.yml, from the repository root.
#
# Proves that check 14 of lint-docs.sh can fail. GitHub runs no job for an oversized workflow
# file, so CI never sees the fault itself: only this fixture shows that the check still works.
set -e
: "${RUNNER_TEMP:?a scratch directory}"

fail=0
T="$RUNNER_TEMP/wfsize"; rm -rf "$T"; mkdir -p "$T"
git archive HEAD | tar -x -C "$T"
cp -R bin/. "$T/bin/"   # the working copy, so that it tests an edit before the commit too
W="$T/.github/workflows"

# A file of exactly $2 bytes that is one YAML comment.
pad() { { printf '#'; head -c "$(($2 - 2))" /dev/zero | tr '\0' x; echo; } > "$1"; }
lint() { rc=0; out="$("$T/bin/lint-docs.sh" 2>&1)" || rc=$?; }
ok() { echo "  ok   $1"; }
bad() { echo "  FAIL $1"; printf '%s\n' "$out" | tail -3; fail=1; }

lint
if [ "$rc" = 0 ]; then ok "the tree as shipped passes"; else bad "the tree as shipped does not pass"; fi
for name in big.yml big.yaml; do
  pad "$W/$name" 512000; lint
  if [ "$rc" = 0 ]; then ok "$name at the limit passes"; else bad "$name at the limit is refused"; fi
  pad "$W/$name" 512001; lint
  case "$rc:$out" in
    1:*".github/workflows/$name is 512001 bytes"*) ok "$name one byte over is refused by name" ;;
    *) bad "$name one byte over is not refused by name (exit $rc)" ;;
  esac
  rm "$W/$name"
done
exit "$fail"
