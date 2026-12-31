--[[
    Copyright (c) 2023 Krowi
    Licensed under the terms of the LICENSE file in this repository.
]]

---@diagnostic disable: undefined-global

local _, addon = ...

-- The migration runner, from Krowi_AchievementFilter; loaded into the addon's own namespace after Store.lua
-- (docs/work/2026-12-31-saved-data). The settings table's Version (absent is 0) counts the migrations that ran. The addon
-- lists them, in order: addon.Settings.Migrations.Steps = { { Name = <what its log line says it did>, Run = function(sv,
-- context) ... return <count> end }, ... }. A released step is never changed, moved or removed: a new one goes at the end.
-- A step reads and writes the raw saved tables only, never the store, which loads after the run. It must be safe to run
-- twice, since an error stops it midway and it runs again at the next load, and must take a table that is not there: a new
-- install runs every step. What the player cannot get back is built apart, checked, and only then put in place.
addon.Settings.Migrations = {}
local migrations = addon.Settings.Migrations

migrations.Steps = {}
migrations.Log = {}     -- the runner's messages, for the addon's debug output
migrations.Failed = nil -- the settings table's MigrationFailed when a step failed at this load

local function Log(text)
    migrations.Log[#migrations.Log + 1] = text
end

-- An error with the stack where it happened, for the failure record a player's saved file carries
local function Traceback(err)
    return tostring(err) .. '\n' .. tostring(debugstack(2))
end

-- An error's message without its stack, for the log
local function Message(err)
    return (tostring(err):match('^[^\n]*'))
end

local function SettingsOf(sv)
    if type(sv.Settings) ~= 'table' then
        sv.Settings = {}
    end
    return sv.Settings
end

local function VersionOf(sv)
    local version = SettingsOf(sv).Version
    return type(version) == 'number' and version or 0
end

-- On an error the chain stops: Version stays, the failure goes in the settings table's MigrationFailed (Step, AddonVersion,
-- Error with its stack, Touched), and the step runs again at the next load. Touched holds what the player set since the
-- first failure, as the store marks it (Store.lua, Touch): a step that writes settings leaves those alone when it runs again
local function RunStep(sv, context, n, step)
    local before = SettingsOf(sv)
    local version, failed = before.Version, before.MigrationFailed
    local touched = type(failed) == 'table' and failed.Step == n and type(failed.Touched) == 'table' and failed.Touched or {}
    local ok, result = xpcall(function() return step.Run(sv, context) end, Traceback)
    local settings = SettingsOf(sv) -- read after the step, in case it put a new table in place
    if not ok then
        settings.Version = version
        settings.MigrationFailed = { Step = n, AddonVersion = context.AddonVersion, Error = result, Touched = touched }
        migrations.Failed = settings.MigrationFailed
        Log(('migration %d: error: %s'):format(n, Message(result)))
        return 'error'
    end
    settings.Version = n
    if type(settings.MigrationFailed) == 'table' and settings.MigrationFailed.Step == n then
        settings.MigrationFailed = nil
    end
    Log(('migration %d: %s (%s)'):format(n, step.Name, tostring(result)))
    return 'migrated'
end

-- At ADDON_LOADED, before anything reads a setting. sv: the addon's saved variables by short name, Settings the store's,
-- changed in place; the caller assigns each back to its global, then hands sv.Settings to addon.Settings.Load and the others
-- to their owners. context: AddonVersion, and whatever the addon's steps need. Returns 'current' (nothing to run),
-- 'migrated' (at least one ran, none failed), 'error' (one failed, the later ones wait) or 'newer' (the file is from a
-- version with more steps; nothing runs and its Version stays).
-- The first entry may be { Name, Own = function(sv, context) } instead, a step that keeps its own Version, failure record
-- and retry: it is asked at every load and returns 'current', 'migrated', or anything else to stop the chain.
function migrations.Run(sv, context)
    migrations.Failed = nil
    if VersionOf(sv) > #migrations.Steps then
        Log(('the saved settings are from a newer version (%d migrations, this version has %d)'):format(VersionOf(sv), #migrations.Steps))
        return 'newer'
    end
    local result = 'current'
    for n, step in ipairs(migrations.Steps) do
        local stepResult
        if step.Own then
            stepResult = step.Own(sv, context)
        else
            local version = VersionOf(sv)
            if version < n - 1 then
                return result
            end
            stepResult = version >= n and 'current' or RunStep(sv, context, n, step)
        end
        if stepResult == 'migrated' then
            result = stepResult
        elseif stepResult ~= 'current' then
            return stepResult
        end
    end
    return result
end