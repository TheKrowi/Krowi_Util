-- Drag.lua outside the game: run from the repo root with <kit>\tools\lua51\lua.exe docs\work\2026-12-28-drag-combat\drag-test.lua
-- The stand-in frame refuses StartMoving and StopMovingOrSizing as the game does: protected, in the lockdown.
local passed, failed = 0, 0
local function Check(what, ok)
    if ok then passed = passed + 1 else failed = failed + 1; print('FAILED ' .. what) end
end

local lockdown, blocked = false, 0
function InCombatLockdown() return lockdown end
local reported
function geterrorhandler() return function(message) reported = message end end

local function NewFrame(isProtected, movable)
    local frame = { events = {}, protected = isProtected, movable = movable ~= false }
    local function Guarded(value)
        return function(self)
            if self.protected and lockdown then blocked = blocked + 1 else self.moving = value end
        end
    end
    frame.StartMoving, frame.StopMovingOrSizing = Guarded(true), Guarded(false)
    function frame:IsProtected() return self.protected end
    function frame:IsMovable() return self.movable end
    function frame:RegisterEvent(event) self.events[event] = true end
    function frame:UnregisterEvent(event) self.events[event] = nil end
    function frame:SetScript(name, func) self[name] = func end
    return frame
end

local made
function CreateFrame() made = NewFrame(false); return made end

local lib, sub = {}, {}
local fresh = true
KROWI_LIBMAN = { NewSubmodule = function() if fresh then lib.Drag = sub; return sub, lib end end }
dofile('Drag.lua')

local function Combat()
    if made.events.PLAYER_REGEN_DISABLED then made.OnEvent(made, 'PLAYER_REGEN_DISABLED') end
    lockdown = true
end

local window = NewFrame(true)
Check('starts', sub.Start(window) and window.moving and sub.IsDragging(window))
Check('stops', sub.Stop(window) and not window.moving and not sub.IsDragging(window))
Check('second stop says no', sub.Stop(window) == false)
Check('no event left', next(made.events) == nil)

local calls, wasLocked, movingThen = 0
sub.Start(window, function(frame)
    calls, wasLocked, movingThen = calls + 1, lockdown, frame.moving
end)
Combat()
Check('combat ends the drag', not window.moving and not sub.IsDragging(window))
Check('callback once, before the lockdown, after the stop', calls == 1 and wasLocked == false and movingThen == false)
Check('the late mouse-up does nothing', sub.Stop(window) == false and calls == 1)
Check('no start in the lockdown', sub.Start(window) == false and not window.moving)
Check('nothing blocked', blocked == 0)

local own = NewFrame(false)
Check('an unprotected frame drags in combat', sub.Start(own) and own.moving and sub.Stop(own) and not own.moving)
lockdown = false

Check('not movable: no', sub.Start(NewFrame(false, false)) == false and sub.Frame == nil)
local other = NewFrame(false)
local told
sub.Start(window, function(frame) told = frame end); sub.Start(other)
Check('a second drag ends the first', not window.moving and other.moving and not sub.IsDragging(window))
Check('and tells its owner', told == window)
Check('stopping the first leaves the second', sub.Stop(window) == false and other.moving)
Check('a refused start leaves the running drag', sub.Start(NewFrame(false, false)) == false and other.moving and sub.IsDragging(other))
told = nil
Check('the same frame again goes on', sub.Start(other, function(frame) told = frame end) and other.moving and told == nil)
Combat()
Check('an unprotected frame ends at the start of combat too', not other.moving and told == other)
lockdown = false
local inside
sub.Start(window, function(frame) inside = sub.IsDragging(frame); error('owner') end)
Combat()
Check('an error in the owner reaches the game', reported ~= nil and reported:find('owner') ~= nil)
Check('and leaves nothing running', inside == false and not window.moving and next(made.events) == nil)
lockdown = false
local restarted
sub.Start(window, function(frame) restarted = sub.Start(frame) end)
Combat()
Check('no new drag from the callback at the start of combat', restarted == false and not window.moving and sub.Frame == nil)
lockdown = false
local third = NewFrame(false)
sub.Start(window, function() restarted = sub.Start(third) end); sub.Start(other)
Check('nor from the callback of a drag another one ended', restarted == false and not third.moving and other.moving and sub.IsDragging(other))
Check('a start works again after a callback', sub.Stop(other) and sub.Start(third) and sub.Stop(third))
Check('a start without a callback', sub.Start(window) and (Combat() or not window.moving))
lockdown = false
Check('IsDragging(nil) is false', sub.IsDragging(nil) == false)

sub.Start(window, function() calls = calls + 1 end)
local first = made
dofile('Drag.lua') -- A newer copy upgrades the same table while a drag runs
Check('an upgrade keeps the event frame', made == first)
Combat()
Check('an upgrade keeps the drag', not window.moving and calls == 2 and blocked == 0)
lockdown = false

window.StopMovingOrSizing(window); window.StartMoving(window)
Combat(); window.StopMovingOrSizing(window)
Check('without the library the stop is blocked (the bug)', blocked == 1 and window.moving)

print(('%d passed, %d failed'):format(passed, failed))
os.exit(failed == 0 and 0 or 1)