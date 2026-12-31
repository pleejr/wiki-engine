# Two defect reports that went wrong

`SKILL.md` step 3 has the rules. These are the cases behind two of them.

## The observation was right, and the fix was wrong

A report said that a lost last line made a tool drop the final item. That was true. It proposed to treat the missing line as damage, and to refuse the whole text. But the hash of that text matched, so the fix would have refused good data, and asked for another paste over the same channel that loses lines. **Report what you saw with confidence, and offer the fix loosely.**

## The fix could not produce the Expected

A report quoted a line that a sibling tool prints by itself, and wanted the same line here. The proposed fix was to print it, "as the sibling does". But the sibling can say it only because it switches to another vault first. Printing alone could never have made the line true. The engine shipped the switch, and the report took an extra round.

**A tool's output is all that you see of it from outside,** so quoting it feels like citing a precedent. Name what the tool does to earn the line, and check that your fix does that too.
