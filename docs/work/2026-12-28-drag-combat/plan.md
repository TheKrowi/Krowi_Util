# Plan: end a window drag when combat starts
Brief: [brief.md](brief.md). Status: done, released in 2.9 (2026-12-30)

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
- `<kit>\tools\lua51\lua.exe docs\work\2026-12-28-drag-combat\drag-test.lua`: 27 passed, 0 failed (2026-12-29)
- Retail, 2026-12-29, a Turnip Punching Bag in Ironforge, in both runs `LockdownInHandler` false, `ProtectedInHandler` true, and the mouse had moved the window first:
  - `/kdp late` (11:17): `KrowiDragProbeWindow:StopMovingOrSizing()` blocked a second into the fight. The bug is real.
  - `/kdp event` (11:18): nothing blocked, and the window stayed where it was let go.
- Retail, `/kdp merchant` with Krowi_ExtendedVendorUI: its `main` (12:09) blocked on `MerchantFrame:StopMovingOrSizing()`, called from its `Gui/WindowMover.lua`; its branch with this library (12:10): nothing blocked, window stayed.
- Mists 5.5.4, 2026-12-29, a taunted cow in Elwynn Forest, same three conditions: `/kdp late` (12:22) blocked, `/kdp event` (12:23) not blocked and the window stayed.
- Mists, `/kdp merchant` with the final `Drag.lua` (after the code review), a training dummy in Northshire: the addon's `main` blocked on `MerchantFrame:StopMovingOrSizing()` (13:10); its branch not blocked, window stayed (13:12). No trader is within reach of a dummy, so the window was opened empty with `ShowUIPanel(MerchantFrame)`.
- The Retail runs above are from before the code review's change, which only wraps the callback and refuses a start inside it.
- The two-copy release test on 2.9, 2026-12-30, Retail 12.1.7 and Mists 5.5.4: all six cases passed, 2.8 next to 2.9 both ways round included., Anniversary and Classic Era.
- What the runs need: BlizzMove off on the character (it takes the vendor window over); the dummy placed before the vendor is opened (a click on the ground places nothing while it is open); the dummy toys share no cooldown, each has an hour, and the game shows it as ready after a restart

## Follow-ups
- Used by Krowi_ExtendedVendorUI since https://github.com/TheKrowi/Krowi_ExtendedVendorUI/pull/165; Krowi_AchievementFilter's `Gui/MovableFrames.lua` has the same drag, and its own session takes it up.
- Check after patch 12.2: does `geterrorhandler()` still report an error in `onInterrupted` to BugGrabber (its `C_ScriptErrors` branch)? If not, `securecallfunction` is the alternative.

## Review findings
| Finding | Fixed in | Lesson |
|---|---|---|
| Taint review 2026-12-28: a second drag ended the first without telling its owner | `Drag.lua` (`Interrupt`), `drag-test.lua` | none: one spot |
| Taint review: a stop the game blocks after all leaves the window on the cursor with nothing to retry it | no retry added: no stop was blocked in the event in four fights on two clients | none |
| Code review 2026-12-29: a callback that starts a drag itself brings the bug back at the start of combat, or leaves a third window on the mouse | `Drag.lua` (`Start` returns false inside the callback), `drag-test.lua` | none: one spot |
| Taint review: a blocked action can name the addon whose copy of the library loaded first | read all errors in the fight test (`Read-GameErrors.ps1 -All`) | none: how the game assigns blame |
| Taint review 2026-12-29, of the code review's change: no findings | nothing | none |
| Taint review: the `merchant` run proves nothing unless the mouse moved the window first | `KrowiDragProbe.lua` (asks the kit for the move) | none: this test only |