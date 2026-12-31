# Brief: a shared settings store, saved-variable owners and migration runner

Asked by Krowi (maintainer), 2026-12-27. Source: idea, from the audit of Krowi_Vendorer's auto sell rules, whose agreed second step is to bring Krowi_AchievementFilter's saved-data system into Krowi_Util ("All looks fine as suggested or recommended, and the things we settled on").
Status: done (signed by the agent, 2026-12-31)

## What you want and why

Krowi_AchievementFilter (KAF) saves its settings and data through a system of its own since 107.0 and 108.0: a settings store that saves only what differs from a default, one owner per saved variable, and numbered migrations that run once. Krowi_Vendorer is about to change what it saves and needs the same, and other addons will follow. The system moves into Krowi_Util so each addon does not write or copy its own.

Players see nothing from this item: no addon uses the new files until it releases with them. Krowi_Vendorer is the first, in its next beta.

## Done when

1. Krowi_Util has three files an addon loads into its own namespace: `SavedData/Store.lua` (`addon.Settings`), `SavedData/Owner.lua` (`addon.SavedVariables`) and `SavedData/Migrations.lua` (`addon.Settings.Migrations`). Evidence: the files, and `CLAUDE.md` describing them.
2. KAF behaves the same on the shared store and owner as on its own. Evidence: in a scratch copy of KAF's `main`, the shared `Store.lua` (with KAF's two profile systems configured) and `Owner.lua` take the place of its own files, with one added line that names the two systems and no other change; its whole headless test run gives the same results as the untouched copy.
3. An addon without profiles (it never calls `SetProfileSystems`) works: a setting is account-wide without naming a scope, `Load` makes only `Account`, and the store adds nothing about profiles or characters (what a file already holds there stays). Asking any store for a profile of a system it does not have is a Lua error that names what was asked for. Evidence: `saved-data-test.lua` in this folder.
4. An addon with one profile system, and with several, works: the systems and their saved section names are the addon's choice; a setting that names no scope is then a profile setting, and one that names no system belongs to the first. Evidence: the same test, and check 2 for two systems.
5. The runner runs each step once and in order, sets `Version` after each, starts at step 1 on a file whose `Version` is missing or no number (a new install included), and stops at the first error: `Version` stays at the last step that passed, `MigrationFailed` records the step, the addon version and the error with its stack, and the step runs again at the next load. A pass of that step clears the record. The results are `"current"`, `"migrated"`, `"error"` and `"newer"`. Evidence: the same test.
6. A saved file from a newer version of the addon (its `Version` is above the number of steps) keeps its `Version`: no step runs and the runner's result says `"newer"`. The store still loads it and saves only what the player changes, as in KAF; an owner stops writing only when its own format number is newer too. Evidence: the same test.
7. Two addons that embed different copies of these files never share state. Evidence: the same test loads the files into two namespaces and changes one.
8. Nothing existing changes: `git diff main --stat` shows no change to a file that ships today, apart from documentation, the changelog and nothing in `Krowi_Util.xml`.

## Decisions

- **Loaded into the addon's namespace, not a LibStub library** (decided by the session). As a shared submodule, a newer copy in another addon would replace the code, and the local tables that hold this addon's settings, after the settings were loaded. In the addon's own namespace each addon runs exactly the code it was tested and released with. That matters most for the code that touches saved files. `Icon.lua` and `Options/*.lua` already work this way. The cost: a fix reaches players per addon, when that addon releases.
- **KAF keeps its own copy for now** (decided by the session). It works, it is released, and its session has other work open. Because check 2 proves the shared store and owner equal, KAF can switch later in an item of its own.
- **The runner is the generic half only** (decided by the session). KAF's move from its old AceDB files (`Check.lua`, `Renames.lua`, `Conversion.lua`, migration 1 with its retry) stays in KAF. `Own` steps and the store's `Touched` marks stay supported, since KAF's store tests cover the marks and KAF needs both to switch later.
- **A step works on the saved tables directly and must be safe to run twice** (decided by the session), as in KAF. A step that moves data the player cannot get back builds its result apart, checks it, and only then puts it in place; the runner cannot do that for it.
- **No scope per character in the store** (decided by the session). Krowi_Vendorer's on/off per character belongs to a rule, so it lives with the rules, in the owner's data.
- **The addon's order at `ADDON_LOADED`** (decided by the session), as in KAF: `Migrations.Run(sv, context)`, the saved variables assigned back, `Settings.Load`, then each owner's `Load`. `Run` makes the settings table on a new install; `Version` and `MigrationFailed` live in it; the addon hands its own version over in `context.AddonVersion`. After a failed step the addon goes on with what is there, and an owner's `Converts` guards the data that waits. `Run` is meant for once a load; a second call only tries a failed step again.
- **An `Own` step** (decided by the session), only as the first entry, keeps its own `Version`, failure record and retry, as KAF's first migration does. It is asked at every load; anything but `"current"` and `"migrated"` stops the chain. It does not run on a newer file.
- **A setting declared again replaces its declaration, also after `Load`** (decided by the session), as in KAF. Loading a file twice in one namespace is not supported.
- **`Owner.lua` keeps KAF's `RunnerVersion`, `Runner` and `Converts`** (decided by the session). They do nothing for an addon that does not name them, and dropping them would make check 2 impossible.
- **A setting declared with an unknown profile system, or with scope "profile" in an addon without systems, is a Lua error at load** (decided by the session): a developer's mistake that must not wait for a player. `SetProfileSystems` after the first `Declare`, or a second time, is an error too, since earlier settings would have another scope. So is a system without a name or section, a name or section used twice, and a section named `Account`, `Version` or `MigrationFailed`. An empty list is the same as no call.

Brief check: 2026-12-31, Sonnet, 62 cases, 2 conflicts, 20 gaps: all settled in the text above, as KAF does it where KAF has an answer.

## Rollout

1. Merge into Krowi_Util's `main`. No addon loads the files, so nothing reaches a player.
2. Krowi_Vendorer builds its new saving on the library's `main` or branch (its own work item).
3. *Gated:* the release of Krowi_Util, on Krowi's go, before Krowi_Vendorer's beta.

## Undo

1. Revert the merge commit. 2. Krowi_Vendorer keeps its current saving until its own item merges. 3. A later release without the files, once no addon loads them.

## Areas of concern

- **Data leaving the machine, money, live devices:** none.
- **Anything irreversible:** saved files, but only once an addon uses this. The runner never deletes by itself; each addon's steps are that addon's item.
- **Taint and secret values:** none. The files touch no Blizzard frame; the only frame is an unnamed one of the addon's own, for `PLAYER_LOGOUT`.
- **Every client the TOC claims:** plain Lua 5.1 and four functions every client has (`CreateFrame`, `UnitName`, `GetRealmName`, `debugstack`).
- **Blizzard API changes, other addons on the same frames, data snapshots:** none.
- **Saved variables:** no layout exists yet for these files in any addon but KAF, whose layout they keep.
- **Every locale, player-facing text:** none. The log lines are for debugging and stay English, as in KAF.
- **Embedded libraries:** new files that no copy registers with LibStub, so no minor changes.

### Rules nothing enforces

- A consumer loads `Store.lua` before `Migrations.lua`, and `Owner.lua` before its own owner files, and calls `SetProfileSystems` before its first `Declare`. The first gives a Lua error at load; the second is checked by the store.
- Steps are never reordered or removed once released. Only the comment in `Migrations.lua` says so.

## Needs you

None. The release of Krowi_Util is asked for when Krowi_Vendorer's beta needs it.

## Out of scope

- Krowi_Vendorer's own rules, settings and conversion.
- Moving KAF or Krowi_ExtendedVendorUI onto the shared files.
- `Options/Options.lua`, `InjectOptions.lua`, `Profiles.lua` and `Icon.lua`, which still read AceDB's tables.
