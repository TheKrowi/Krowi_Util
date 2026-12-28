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
    local frame, onCombat = sub.Frame, sub.OnCombat
    sub.Frame, sub.OnCombat = nil, nil
    sub.EventFrame:UnregisterEvent('PLAYER_REGEN_DISABLED')
    frame:StopMovingOrSizing()
    return frame, onCombat
end

-- Starts dragging the frame; false when it cannot be moved now. onCombat(frame) runs right after combat ended the drag,
-- while the frame can still be placed; the player's own mouse-up comes later, and Stop returns false then.
function sub.Start(frame, onCombat)
    if not frame:IsMovable() or (InCombatLockdown() and frame:IsProtected()) then
        return false
    end
    if sub.Frame then
        EndDrag()
    end
    sub.Frame, sub.OnCombat = frame, onCombat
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
    if not sub.Frame then
        return
    end
    local frame, onCombat = EndDrag()
    if onCombat then
        onCombat(frame)
    end
end)