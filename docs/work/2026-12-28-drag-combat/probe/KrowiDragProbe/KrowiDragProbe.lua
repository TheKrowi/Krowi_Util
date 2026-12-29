-- Throwaway test addon, never released. Out of combat type one of these, then start a fight:
--   /kdp late      a protected window of its own, the drag stopped a second into the fight (the bug, the control)
--   /kdp event     the same window, the drag stopped inside PLAYER_REGEN_DISABLED (the fix)
--   /kdp merchant  the open vendor window made protected, dragged through its own mouse scripts, the mouse-up a second in
-- The kit's -WaitForDone moves the mouse 150 pixels after that; then start the fight without the mouse (/startattack).
-- Each run is one entry in KrowiDragProbe_Log, and a line in chat.
local run, window

local function Note(key, value)
    run[key] = value
    print('|cff00ff00KDP|r', run.Arm, key, tostring(value))
end

local function AddSecureChild(frame)
    if not frame.KrowiDragProbeChild then
        frame.KrowiDragProbeChild = CreateFrame('Button', nil, frame, 'SecureActionButtonTemplate')
        frame.KrowiDragProbeChild:SetSize(20, 20)
        frame.KrowiDragProbeChild:SetPoint('BOTTOMRIGHT')
    end
end

local function GetWindow()
    if not window then
        window = CreateFrame('Frame', 'KrowiDragProbeWindow', UIParent)
        window:SetSize(300, 150)
        window:SetPoint('CENTER', 0, 200)
        window:SetMovable(true)
        window.Fill = window:CreateTexture(nil, 'BACKGROUND')
        window.Fill:SetAllPoints()
        window.Fill:SetColorTexture(0.1, 0.4, 0.8, 0.8)
        AddSecureChild(window)
    end
    return window
end

local function RunScript(frame, name)
    frame:GetScript(name)(frame, 'LeftButton')
end

-- A spot 150 pixels beside the cursor; the kit moves the mouse there, and the dragged window has to follow
local target
local function AskForMove(frame)
    if not target then
        target = CreateFrame('Frame', nil, UIParent)
        target:SetSize(20, 20)
        target:SetFrameStrata('TOOLTIP')
        target:EnableMouse(true)
    end
    local scale = UIParent:GetEffectiveScale()
    local x, y = GetCursorPosition()
    target:ClearAllPoints()
    target:SetPoint('CENTER', UIParent, 'BOTTOMLEFT', x / scale + 150, y / scale)
    target:Show()
    target:SetScript('OnUpdate', function() -- No OnEnter: the game sends none while a frame is being moved
        local nowX, nowY = GetCursorPosition()
        if math.abs(nowX - x - 150 * scale) > 6 or math.abs(nowY - y) > 6 then
            return
        end
        target:Hide()
        Note('LeftMoved', frame:GetLeft())
        if KrowiGameInput then
            KrowiGameInput.Done()
        end
    end)
    Note('AskedKit', KrowiGameInput and KrowiGameInput.HoverAt(target) or false)
end

local events = CreateFrame('Frame')
events:RegisterEvent('PLAYER_REGEN_DISABLED')
events:RegisterEvent('ADDON_ACTION_BLOCKED')
events:RegisterEvent('ADDON_ACTION_FORBIDDEN')
events:SetScript('OnEvent', function(_, event, blamed, func)
    if not run or run.Done then
        return
    end
    if event ~= 'PLAYER_REGEN_DISABLED' then
        Note('Blocked', (run.Blocked and run.Blocked .. '; ' or '') .. tostring(blamed) .. ' ' .. tostring(func))
        return
    end
    local frame, arm = run.Arm == 'merchant' and MerchantFrame or GetWindow(), run.Arm
    Note('LockdownInHandler', InCombatLockdown())
    Note('ProtectedInHandler', frame:IsProtected())
    if arm == 'event' then
        frame:StopMovingOrSizing()
        local left, bottom = frame:GetLeft(), frame:GetBottom()
        frame:ClearAllPoints()
        frame:SetPoint('BOTTOMLEFT', UIParent, 'BOTTOMLEFT', left, bottom)
        Note('BlockedInHandler', run.Blocked or false)
    end
    C_Timer.After(1, function()
        Note('LockdownAfter', InCombatLockdown())
        Note('ProtectedAfter', frame:IsProtected())
        Note('LeftBefore', run.Left)
        Note('LeftAfter', frame:GetLeft())
        if arm == 'late' then
            frame:StopMovingOrSizing()
        elseif arm == 'merchant' then
            RunScript(frame, 'OnMouseUp')
        end
        C_Timer.After(1, function()
            Note('Blocked', run.Blocked or false)
            Note('Done', true)
        end)
    end)
end)

SLASH_KROWIDRAGPROBE1 = '/kdp'
SlashCmdList.KROWIDRAGPROBE = function(arm)
    if InCombatLockdown() or (arm ~= 'late' and arm ~= 'event' and arm ~= 'merchant') then
        print('KDP: out of combat, /kdp late, event or merchant')
        return
    end
    KrowiDragProbe_Log = KrowiDragProbe_Log or {}
    run = { Arm = arm, Time = date('%Y-%m-%d %H:%M:%S'), Build = (select(4, GetBuildInfo())) }
    tinsert(KrowiDragProbe_Log, run)
    if arm == 'merchant' then
        if not MerchantFrame:IsShown() then
            Note('Done', 'no vendor open')
            return
        end
        AddSecureChild(MerchantFrame)
        run.Left = MerchantFrame:GetLeft()
        RunScript(MerchantFrame, 'OnMouseDown')
    else
        run.Left = GetWindow():GetLeft()
        GetWindow():StartMoving()
    end
    Note('Armed', true)
    AskForMove(arm == 'merchant' and MerchantFrame or GetWindow())
end