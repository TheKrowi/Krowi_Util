# Plan: end a window drag when combat starts
Brief: [brief.md](brief.md). Status: building

## Files that change
- `Drag.lua` (new), `Krowi_Util.xml`: the submodule
- `CLAUDE.md`, `_Packaging/Changelog.md`, `_Packaging/Description.md`
- `docs/sdlc-playbook.md`: bootstrapped with this work item
- `probe/KrowiDragProbe/`: a throwaway test addon, never packaged; removed from the game after the runs

## Order of work
1. `drag-test.lua` and `Drag.lua`
2. The probe in a real fight, first `late` (the bug), then `event` (the fix), before anything is merged
3. Krowi_ExtendedVendorUI on its own branch, tested with the probe's `merchant` run before and after
4. Reviews, PRs

## Risks
- The vendor window or the probe's window may not be protected at all, which would make both runs pass without meaning: each run records `IsProtected`.
- If the late run is not blocked, there is no bug: stop and close the issue instead.

## Proof
- `<kit>\tools\lua51\lua.exe docs\work\2026-12-28-drag-combat\drag-test.lua`: 17 passed, 0 failed (2026-12-28)
- `/kdp late`, `/kdp event`, `/kdp merchant` with a training dummy: not run yet

## Follow-ups
None yet.

## Review findings
| Finding | Fixed in | Lesson |
|---|---|---|