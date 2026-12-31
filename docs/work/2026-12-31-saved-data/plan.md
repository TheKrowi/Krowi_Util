# Plan: a shared settings store, saved-variable owners and migration runner
Brief: [brief.md](brief.md). Status: in progress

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
- `lua.exe docs\work\2026-12-31-saved-data\saved-data-test.lua`: `50 passed, 0 failed`.
- KAF's `run-tests.lua` on both copies (KAF `main`, 2026-12-31): the two outputs, 2525 lines, are identical; 2239 checks passed, 0 failed. With one section name broken on purpose the `store` suite fails, so it does run the shared file.
- No in-game run: no addon loads the files yet. Krowi_Vendorer's work item runs them in the game.

## Follow-ups
None.

## Review findings
| Finding | Fixed in | Lesson |
|---|---|---|