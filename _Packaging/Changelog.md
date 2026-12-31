# Changelog
All notable changes to this project will be documented in this file.

## 2.10
### Added
- `SavedData/Store.lua`, `SavedData/Owner.lua` and `SavedData/Migrations.lua`, which an addon loads into its own namespace: a settings store that saves only what differs from a default, with or without profiles, one owner per saved variable, and numbered migrations of the saved file

## 2.9 - 2026-12-30
### Added
- `Drag` submodule: `Drag.Start(frame, onInterrupted)`, `Drag.Stop(frame)` and `Drag.IsDragging(frame)` drag a window that can be protected, and end the drag when combat starts, before the game blocks it
### Changed
- Updated supported interfaces: `120105 → 120107` (Midnight 12.1.7)

## 2.8 - 2026-10-22
### Added
- `IsForever`, true on WoW Forever (16001). `IsClassicEra` stays true there as well, as before, since Forever's build is 1.x
- `IsModern`, true where the game runs Retail's interface: Retail and WoW Forever

### Changed
- Library version 4 → 5, so this copy replaces an older embedded one
- Updated supported interfaces: `120105, 120100 → 120105` (Midnight 12.1.5; 12.1.0 is no longer live), added `16001` (WoW Forever)
- `Options/Options.lua` gives the options pages Retail's width wherever `IsModern` is true, so also on WoW Forever

## 2.7 - 2026-10-13
### Fixed
- `IsWrathClassic` and `IsCataClassic` are back, and `IsClassicWithAchievements` includes them again, as before the Midnight update of November 2025. Since then, addons on the Wrath (38002) client read nil for both and took their non-Classic branches
- Library version 3 → 4, so this copy replaces an older embedded one
- Options open through the settings panel on every client that has one, Wrath Classic included; the old Interface Options path only runs where the client has no settings panel

### Changed
- Updated supported interfaces: `120007 → 120105, 120100` (Midnight 12.1.0 and 12.1.5), added `38002` (Wrath Classic), `20505 → 20506` (Burning Crusade Anniversary), `11508 → 11509` (Classic Era)

## 2.6 - 2026-06-28
### Added
- Version was missing from translations

## 2.5 - 2026-06-24
### Changed
- Replaced `GameTooltip` with a dedicated `Krowi_Tooltip` frame (a `GameTooltipTemplate`-derived frame declared in `Krowi_Util.xml`) for the addon compartment icon tooltip; this avoids UI taint by never touching the global `GameTooltip` from addon code, removing the need for the `securecall` wrapper on hide
- Updated supported interfaces: `120005 → 120007` (Midnight patch), `50503 → 50504` (Mists Classic patch)

## 2.4 - 2026-06-10
### Fixed
- `GameTooltip:Hide()` in `Icon:OnAddonCompartmentLeave` is now called via `securecall` to prevent UI taint (dev note: calling `GameTooltip:Hide()` directly from addon code marks the `GameTooltip` object as tainted; this cascades through `GameTooltip_ClearWidgetSet` → `UpdateWidgetLayout` → `DefaultWidgetLayout` → `LayoutFrame.lua`, producing repeated `attempt to compare a secret number value (execution tainted by ...)` errors that auto-fire every ~20–30 seconds, commonly triggered by hovering map POIs or entering/leaving combat; wrapping in `securecall` keeps the call in a protected context so Blizzard's layout code never sees the taint)

## 2.3 - 2026-06-03
### Added
- `lib.IsClassicEra` for WoW Classic Era (version 1.x)
- `lib.IsBCCClassic` for Burning Crusade Classic (version 2.x)

### Changed
- Updated supported interfaces: removed 110207 (The War Within), kept 120005 (Midnight), 50503, 20505, 11508

## 2.2 - 2026-01-18
### Changed
- KROWI_LIBMAN:NewAddon can now receive SilentLocalization option

## 2.1 - 2026-01-15
### Changed
- Updated the Settings opening process to work with 12.0

## 2.0 - 2026-01-14
### Added
- **New LibMan Architecture**: Complete refactor to use KROWI_LIBMAN library management system
- **LocalizationHelper Module**: New module providing improved localization handling with `InitLocalization`, `NewDefaultLocale`, `NewLocale`, and `GetLocale` functions

### Changed
- **Breaking**: Migrated from standalone library to LibMan-based submodule architecture
- **Code Style**: Standardized code style across all files:
  - Removed semicolons
  - Changed string literals from double quotes to single quotes
  - Improved code consistency and readability
- **License Headers**: Updated all file headers to reference LICENSE file instead of inline license text

## 1.0.14 - 2026-01-10
### Added
- Support for WoW 12.0.0 (Midnight)

### Changed
- Improved localization handling

### TBC Classic
- Support added

## 1.0.13 - 2025-12-29
### Changed
- Updated `lib.IsMainline` to use `WOW_PROJECT_ID == WOW_PROJECT_MAINLINE` instead of version-specific checks

## 1.0.12 - 2025-12-07
### Changed
- Codebase for upload