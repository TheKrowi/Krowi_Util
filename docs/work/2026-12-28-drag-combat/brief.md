# Brief: end a window drag when combat starts
Asked by Krowi. Source: [Krowi_ExtendedVendorUI issue 159](https://github.com/TheKrowi/Krowi_ExtendedVendorUI/issues/159).
Status: draft

## What you want and why
A player drags a Blizzard window (the vendor window, the achievement window, the calendar) and combat starts. When another addon has a secure button on that window, letting go is blocked: an error, and the window may keep following the mouse. The drag should simply end when combat starts, with the window left where it was dragged to. Krowi: "I think it's a general thing. If combat starts, every add-on stops. So maybe we need to find a solution for that one."

## Done when
1. In a real fight on Retail, stopping a drag of a protected window after the lockdown is blocked, and stopping it inside `PLAYER_REGEN_DISABLED` is not. Evidence: the `late` and `event` runs of `probe/KrowiDragProbe`, with `ProtectedInHandler` true in both.
2. The same on Mists.
3. `drag-test.lua` passes.
4. A consumer's window (Krowi_ExtendedVendorUI, with the vendor window made protected) ends its drag at the start of a real fight, keeps the spot and gives no blocked-action error. Evidence: the probe's `merchant` run before and after the change.

## Root cause
`StartMoving` and `StopMovingOrSizing` are protected functions (`IsProtectedFunction = true`, wow-ui-source live `Blizzard_APIDocumentationGenerated/SimpleFrameAPIDocumentation.lua:1548-1575`): blocked in the lockdown on a protected frame, which a frame becomes when a secure button is put on it. The addons call the stop from the mouse-up (Krowi_ExtendedVendorUI `Gui/WindowMover.lua:217` and `:247`, Krowi_AchievementFilter `Gui/MovableFrames.lua:48`), which can come after the lockdown began. `PLAYER_REGEN_DISABLED` is a synchronous event (`UnitDocumentation.lua:3885-3889`) that comes before the lockdown.

## Decisions
**Where the fix lives: once in Krowi_Util, or the same lines in each addon?** Once in the library: both addons, and later ones, behave the same, and it costs a library release. Krowi agreed to the library on 2026-12-28 (a thumbs-up on the explanation that answered his question). Releases are asked for separately.

Decided by the session:
- A new submodule, `addon.Util.Drag`, with `Start(frame, onInterrupted)`, `Stop(frame)` and `IsDragging(frame)`. The consumer keeps its own mouse scripts and its own way of saving the spot, which differ per addon.
- One drag at a time, since there is one mouse; a drag whose mouse-up got lost ends when another begins, and its owner is told the same way as at the start of combat.
- `Start` refuses a protected frame in the lockdown, which is blocked today.
- The event is registered only while a drag runs.

## Rollout
1. This library: PR, merge.
2. Krowi_ExtendedVendorUI: its own PR, merged once it can point at the released library.
3. **Gated:** the Krowi_Util release (2.9), on Krowi's go.
4. Krowi_AchievementFilter takes it up in its own session.

## Undo
Revert the merge; no saved data is involved. After a release: a new release without the use of the submodule in the consumer.

## Areas of concern
- Data leaving the machine, money, live devices, irreversible steps: none.
- Taint: `StopMovingOrSizing` from addon code, as today, only earlier. The submodule writes no field on the dragged frame.
- Clients: the same API on all six; the timing is proven on Retail and Mists.
- Other addons on the same frames: the reason for the bug. Nothing of theirs is touched.
- Saved variables, locales, player-facing text: none here.
- Embedded copies: a new submodule at minor 0, so any copy that has it registers it; consumers without it are unaffected.

### Rules nothing enforces
A changed `Drag.lua` raises its minor (`CLAUDE.md`, *Versioning*).

## Needs you
The release of Krowi_Util 2.9, when the two addons are ready for it.

## Out of scope
Resizing (Krowi_ExtendedVendorUI's corner grip already waits for the end of combat before it sizes the window, `Gui/MerchantFrame.lua:111-115`) and windows of the addons' own, which are never protected.