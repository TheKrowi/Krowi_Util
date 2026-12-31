# Plan: a shared settings store, saved-variable owners and migration runner
Brief: [brief.md](brief.md). Status: done

## Files that change
- `SavedData/Store.lua`, `SavedData/Owner.lua`: made from Krowi_AchievementFilter's (KAF) `main` by a script, with only the profile systems and comments changed.
- `SavedData/Migrations.lua`: the generic half of KAF's runner.
- `CLAUDE.md`, `_Packaging/Changelog.md`, `saved-data-test.lua` in this folder.

## Order of work
1. Copy KAF's `main` to a scratch folder twice and run its headless suites on one.
2. Make the three files; put the store and owner into the second copy and run the suites there.
3. The tests for what KAF does not have: no profiles, one system, the runner, two namespaces.
4. Review, PR, merge. No release.

## Risks
- A difference from KAF that its suites miss: the script stops when a text it replaces is not found exactly once, so every change to KAF's code is listed in it.
- The version number of the next release (2.10) is only a changelog header; the release sets it.

## Proof
- `lua.exe docs\work\2026-12-31-saved-data\saved-data-test.lua`: `63 passed, 0 failed`.
- KAF's `run-tests.lua` on both copies (KAF `main`, 2026-12-31): the two outputs, 2525 lines, are identical; 2239 checks passed, 0 failed. With one section name broken on purpose the `store` suite fails, so it does run the shared file. Run again after the review's fixes: the same results (two lines differ in how the console wrote a middle dot).
- No in-game run: no addon loads the files yet. Krowi_Vendorer's work item runs them in the game.

## Follow-ups
None.

## Review findings
| Finding | Fixed in | Lesson |
|---|---|---|
| An owner's table made by the first write, or by a first install without `Converts`, had no format number: a later version took it for the old format, an older one for its own | `Owner.lua`, `Make` | none: tests in `saved-data-test.lua` |
| `Defaults` ran on the keys that wait for their conversion | `Owner.lua`, `Load` | none: test |
| A failed step kept no marks of what the player set since, and lost them at a second failure | `Migrations.lua`, `Touched` | none: test |
| A failed step that had replaced the settings table lost `Version` | `Migrations.lua` | none: test |
| A profile change inside `WithDefaults` changed the real saved table | `Store.lua`, `NotInDefaults` | none: test |
| A field removed from an object setting comes back after a reload | not changed: Krowi_AchievementFilter saves its objects this way; the rule is in the comment above `Declare` | that comment |

Krowi_AchievementFilter's own copy has the first two, the fourth and the fifth too; its session is told.