--[[
    Copyright (c) 2023 Krowi
    Licensed under the terms of the LICENSE file in this repository.
]]

---@diagnostic disable: undefined-global

local sub, parent = KROWI_LIBMAN:NewSubmodule('Drag', 0)
if not sub or not parent then return end

-- Dragging a window that can be protected: Blizzard's own, once any addon puts a secure button on it. In the combat
-- lockdown StartMoving and StopMovingOrSizing are blocked on such a frame, so a drag that combat interrupts could not be
-- ended any more. PLAYER_REGEN_DISABLED comes just before the lockdown: a running drag ends there.

sub.EventFrame = sub.EventFrame or CreateFrame('Frame') -- The same frame after an upgrade by a newer copy

local function EndDrag()
    local frame, onInterrupted = sub.Frame, sub.OnInterrupted
    sub.Frame, sub.OnInterrupted = nil, nil
    sub.EventFrame:UnregisterEvent('PLAYER_REGEN_DISABLED')
    frame:StopMovingOrSizing()
    return frame, onInterrupted
end

local function Interrupt()
    local frame, onInterrupted = EndDrag()
    if onInterrupted then
        sub.IsInterrupting = true -- A drag started now would outlive the lockdown, or be lost under the one that starts
        xpcall(function() onInterrupted(frame) end, geterrorhandler())
        sub.IsInterrupting = nil
    end
end

-- Starts dragging the frame; false when it cannot be moved now. onInterrupted(frame) runs right after the start of combat
-- (or of another frame's drag) ended this one, while the frame can still be placed; the player's own mouse-up comes later,
-- and Stop returns false then. Start returns false inside onInterrupted.
function sub.Start(frame, onInterrupted)
    if sub.IsInterrupting or not frame:IsMovable() or (InCombatLockdown() and frame:IsProtected()) then
        return false
    end
    if sub.Frame and sub.Frame ~= frame then -- Its mouse-up got lost; the same frame again just goes on
        Interrupt()
    end
    sub.Frame, sub.OnInterrupted = frame, onInterrupted
    sub.EventFrame:RegisterEvent('PLAYER_REGEN_DISABLED')
    frame:StartMoving()
    return true
end

-- Ends the frame's drag; false when it was not being dragged, or combat ended it already
function sub.Stop(frame)
    if sub.Frame ~= frame then
        return false
    end
    EndDrag()
    return true
end

function sub.IsDragging(frame)
    return sub.Frame ~= nil and sub.Frame == frame
end

sub.EventFrame:SetScript('OnEvent', function()
    if sub.Frame then
        Interrupt()
    end
end)