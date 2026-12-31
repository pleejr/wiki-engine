#!/usr/bin/env bash
# Run by the "Crossover finalize" step of ci.yml, from the repository root. It is a file of its
# own because GitHub runs no job for a workflow file over 500 KB: it records one failed run
# under the file's name, and a pull request gets no checks at all.
#
# chk evals its test, so shellcheck cannot see the variables a quoted test reads.
# shellcheck disable=SC2034
set -e
: "${RUNNER_TEMP:?a scratch directory}"

# The receipt was compared with the export ledger, never with the page itself, so an
# edit made after the export was deleted unsent. And only a bare [[slug]] became a
# tombstone: a labelled link, or one to a heading, was left pointing at nothing.
fail=0; chk() { if eval "$2"; then echo "  ok   $1"; else echo "  FAIL $1"; fail=1; fi; }
T="$RUNNER_TEMP/xofin"; rm -rf "$T"; mkdir -p "$T/o/memory" "$T/d"
printf -- '---\ntitle: a\nboundary: work\n---\nBody.\n' > "$T/o/memory/note.a.md"
printf '%s\n' '[[note.a]] [[note.a|the label]] [[note.a#part]] [[note.a#part|both]] [[note.a^b1]] [[note.a#h\x]] | [[note.a\|cell]] | [[note-a]] [[note.a.b]]' > "$T/o/memory/links.md"
./bin/crossover.sh export --vault "$T/o" --batch F1 memory/note.a.md > "$T/block" 2>/dev/null
./bin/crossover.sh import --vault "$T/d" < "$T/block" > "$T/receipt" 2>/dev/null
cp "$T/o/memory/note.a.md" "$T/sent"; echo "added later" >> "$T/o/memory/note.a.md"
rc=0; ./bin/crossover.sh finalize --vault "$T/o" --batch F1 < "$T/receipt" 2> "$T/err" || rc=$?
chk "a page changed after the export is refused by name" '[ "$rc" != 0 ] && grep -q "changed after the export: memory/note.a.md" "$T/err"'
chk "...and nothing is deleted or rewritten" 'grep -q "added later" "$T/o/memory/note.a.md" && grep -qF "[[note.a|the label]]" "$T/o/memory/links.md"'
cp "$T/sent" "$T/o/memory/note.a.md"
./bin/crossover.sh finalize --vault "$T/o" --batch F1 < "$T/receipt" 2>/dev/null || fail=1
chk "the page as sent is deleted" '[ ! -e "$T/o/memory/note.a.md" ]'
m="(migrated -> d, $(date -u +%Y-%m-%d))"
chk "every form of the link is a tombstone, and a similar name is left alone" '[ "$(cat "$T/o/memory/links.md")" = "note.a $m the label $m note.a $m both $m note.a $m note.a $m | cell $m | [[note-a]] [[note.a.b]]" ]'
# A second export records the new text of EVERY page, so the other side must not call
# a page it has in the old text verified: finalize would then delete the edit unsent.
B="$T/b"; mkdir -p "$B/o/memory" "$B/d"
for p in a b c; do printf -- '---\ntitle: %s\nboundary: work\n---\nBody.\n' "$p" > "$B/o/memory/$p.md"; done
printf 'caf\351 [[a]]\n' > "$B/o/memory/latin.md"
xo() { local v="$1"; shift; ./bin/crossover.sh "$1" --vault "$B/$v" "${@:2}" 2>> "$B/err"; }
all=(memory/a.md memory/b.md memory/c.md)
xo o export --batch F2 "${all[@]}" > "$B/block"; xo d import < "$B/block" > "$B/receipt" || true
echo "edit b" >> "$B/o/memory/b.md"; echo "edit c" >> "$B/o/memory/c.md"
rc=0; xo o finalize --batch F2 < "$B/receipt" || rc=$?
chk "every changed page is named" '[ "$rc" != 0 ] && grep -q "changed after the export: memory/b.md memory/c.md" "$B/err"'
xo o export --batch F2 --block 2 "${all[@]}" > "$B/block"; xo d import --overwrite < "$B/block" > "$B/receipt" || true
rc=0; xo o finalize --batch F2 < "$B/receipt" || rc=$?
chk "an edit that was not sent again keeps the batch incomplete" 'grep -q "^status incomplete" "$B/receipt" && [ "$rc" != 0 ] && grep -q "edit c" "$B/o/memory/c.md"'
xo o export --batch F2 --block 3 "${all[@]}" > "$B/block"; xo d import --overwrite < "$B/block" > "$B/receipt" || true
rc=0; xo o finalize --batch F2 < "$B/receipt" || rc=$?
chk "sent again, both edits arrive and the batch is finalized" '[ "$rc" = 0 ] && [ ! -e "$B/o/memory/c.md" ] && grep -q "edit b" "$B/d/memory/b.md" && grep -q "edit c" "$B/d/memory/c.md"'
chk "a file that is not valid UTF-8 gets its tombstone too" 'LC_ALL=C grep -qF "a (migrated" "$B/o/memory/latin.md"'
# The receipt may say `written` only for text that is really there. Each case below
# used to end all-verified, and finalize then deleted the only copy.
fresh() { rm -rf "$B"; mkdir -p "$B/o/memory" "$B/d/memory"; for p in a b; do printf -- '---\ntitle: %s\nboundary: work\n---\nBody.\n' "$p" > "$B/o/memory/$p.md"; done; }
all=(memory/a.md memory/b.md)
held() { grep -q "^status incomplete" "$B/receipt" && ! xo o finalize --batch F3 < "$B/receipt" && [ -e "$B/o/memory/a.md" ]; }
fresh; xo o export --batch F3 "${all[@]}" > "$B/block"; mkdir "$B/d/memory/a.md"
xo d import --overwrite < "$B/block" > "$B/receipt" || true
chk "a write that fails is not called written" 'held && grep -q "memory/a.md status write-failed" "$B/receipt"'
fresh; printf 'boundary: personal\n' > "$B/d/CLAUDE.md"; printf 'caf\351\nlast line\n' >> "$B/o/memory/a.md"
xo o export --batch F3 "${all[@]}" > "$B/block"; xo d import < "$B/block" > "$B/receipt" || true
chk "a page that is not valid UTF-8 arrives whole" 'grep -q "^last line" "$B/d/memory/a.md"'
fresh; xo o export --batch F3 --block 1 "${all[@]}" > "$B/old"; echo "edit a" >> "$B/o/memory/a.md"
xo o export --batch F3 "${all[@]}" > "$B/block"; xo d import < "$B/block" > /dev/null || true
xo o export --batch F3 --block 2 "${all[@]}" > "$B/two"
rc=0; cat "$B/old" "$B/two" | xo d import --overwrite > /dev/null || rc=$?
chk "a paste that mixes two exports writes nothing" '[ "$rc" != 0 ] && grep -q "edit a" "$B/d/memory/a.md"'
grep -v "^item .*b.md" "$B/old" | xo d import --overwrite > /dev/null || true
xo d import < "$B/two" > "$B/receipt" || true
chk "an old block with a damaged manifest does not count as the new text" held
fresh; xo o export --batch F3 --block 1 "${all[@]}" > "$B/old"; xo d import < "$B/old" > /dev/null || true; rm "$B/d/memory/a.md"
xo o export --batch F3 --block 2 "${all[@]}" | xo d import > "$B/receipt" || true
chk "a page that has left the destination does not count" held
{ sed 's/^batch F3$/batch F 3/' "$B/old"; sed 's/^batch F3$/batch F 4/' "$B/old"; } > "$B/block"; rc=0; xo d import < "$B/block" > /dev/null || rc=$?
chk "a paste that mixes two batches writes nothing" '[ "$rc" != 0 ] && [ ! -e "$B/d/memory/a.md" ]'
# A disk that fills up: cat stops halfway, and fails, on its way to the page.
fresh; mkdir "$B/shim"; printf '#!/bin/sh\n[ -n "$1" ] || exec /bin/cat\n/bin/cat "$@" | head -c 20; exit 1\n' > "$B/shim/cat"; chmod +x "$B/shim/cat"
printf 'boundary: work\n' > "$B/d/CLAUDE.md"   # with one, sed makes the copy, and cat only writes the page
echo "the page before" > "$B/d/memory/a.md"; xo o export --batch F3 "${all[@]}" > "$B/block"
PATH="$B/shim:$PATH" ./bin/crossover.sh import --vault "$B/d" --overwrite < "$B/block" > /dev/null 2>&1 || true
chk "a write that stops halfway leaves the page as it was" '[ "$(cat "$B/d/memory/a.md")" = "the page before" ] && [ -z "$(find "$B/d/memory" -name "*.part")" ] && [ ! -e "$B/d/memory/b.md" ]'
# A folder in the place of the backup file stops sed, also for root, after page a is swept.
fresh; echo "[[a]]" > "$B/o/memory/c.md"; all+=(memory/c.md); mkdir -p "$B/o/locked/l.md.bak/x"; echo "[[b]]" > "$B/o/locked/l.md"
xo o export --batch F3 "${all[@]}" | xo d import > "$B/receipt" || true
rc1=0; xo o finalize --batch F3 < "$B/receipt" || rc1=$?; rm -rf "$B/o/locked/l.md.bak"
rc=0; sed 's/^/  /; s/$/ /' "$B/receipt" | xo o finalize --batch F3 || rc=$?
chk "an interrupted finalize can be run again, also with a padded receipt" '[ "$rc1" != 0 ] && [ "$rc" = 0 ] && grep -q "b (migrated" "$B/o/locked/l.md"'
all=(memory/a.md memory/b.md)
fresh; xo o export --batch F3 --copy "${all[@]}" > /dev/null
chk "a copy sent again without --copy is refused" '! xo o export --batch F3 --block 1 "${all[@]}" > /dev/null'
exit "$fail"
