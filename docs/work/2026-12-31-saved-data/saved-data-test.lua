-- SavedData/*.lua outside the game: run from the repo root with
-- <kit>\tools\lua51\lua.exe docs\work\2026-12-31-saved-data\saved-data-test.lua
local passed, failed = 0, 0
local function Check(what, ok)
    if ok then passed = passed + 1 else failed = failed + 1; print('FAILED ' .. what) end
end
local function Throws(what, pattern, fn, ...)
    local ok, err = pcall(fn, ...)
    Check(what .. ' (' .. tostring(err) .. ')', not ok and tostring(err):find(pattern) ~= nil)
end

local logout = {}
function CreateFrame()
    local frame = {}
    function frame:RegisterEvent(event) self.Event = event end
    function frame:SetScript(_, fn) if self.Event == 'PLAYER_LOGOUT' then logout[#logout + 1] = fn end end
    return frame
end
function UnitName() return 'Tester' end
function GetRealmName() return 'Realm' end
function debugstack() return debug.traceback() end

local function New()
    local addon = {}
    for _, file in ipairs({ 'Store', 'Owner', 'Migrations' }) do
        assert(loadfile('SavedData/' .. file .. '.lua'))('Test', addon)
    end
    return addon, addon.Settings
end
local function Keys(t)
    local names = {}
    for key in pairs(t) do names[#names + 1] = tostring(key) end
    table.sort(names)
    return table.concat(names, ',')
end

-- [[ 3: an addon without profiles ]] --
do
    local _, s = New()
    s.Declare('a.on', { Default = true })
    s.Declare('a.size', { Default = 5, Min = 1, Max = 9, Step = 1 })
    s.Declare('a.map', { Kind = 'map' })
    s.Declare('a.icon', { Kind = 'object', Default = { Hide = false } })
    Check('a setting is account-wide without a scope', s.Declaration('a.on').Scope == 'account')
    Check('the default before the load', s.Get('a.on') == true)
    Throws('no write before the load', 'before the store loaded', s.Set, 'a.on', false)
    local saved = {}
    s.Load(saved)
    Check('Load makes only Account', Keys(saved) == 'Account')
    local fired = 0
    s.OnChange('a.on', function() fired = fired + 1 end)
    s.Set('a.on', false)
    Check('saved in Account', saved.Account['a.on'] == false and s.Get('a.on') == false and fired == 1)
    s.Set('a.on', true)
    Check('a default is not saved', saved.Account['a.on'] == nil and fired == 2)
    s.SetEntry('a.map', 7, true)
    Check('a map entry', saved.Account['a.map'][7] == true and s.GetEntry('a.map', 7) == true)
    s.GetObject('a.icon').Pos = 90
    logout[#logout]()
    Check('the object saved at logout as its difference', saved.Account['a.icon'].Pos == 90 and saved.Account['a.icon'].Hide == nil)
    s.Set('a.size', 8)
    local read, inside = s.WithDefaults(function() s.Set('a.on', false); return s.Get('a.size') end)
    Check('WithDefaults', read and inside == 5 and s.Get('a.size') == 8 and s.Get('a.on') == true)
    Check('still only Account', Keys(saved) == 'Account')
    local row = s.Row('a.size', {})
    row.set(nil, 3)
    Check('a row', row.min == 1 and row.max == 9 and row.get() == 3)
    Throws('no profiles', 'unknown profile system options', s.Profiles, 'options')
    Throws('no profile switch', 'unknown profile system options', s.SetProfile, 'options', 'X')
    Throws('no profile, none named', 'unknown profile system nil', s.CurrentProfile)
    Throws('no profile callback', 'unknown profile system options', s.OnProfileChanged, 'options', print)
    Throws('no profile setting', 'unknown profile system', s.Declare, 'a.bad', { Scope = 'profile' })
    Throws('no setting of a system', 'unknown profile system', s.Declare, 'a.bad', { System = 'options' })
    Throws('an undeclared key', 'undeclared key', s.Get, 'a.none')

    local old = { Account = {}, Options = { Profiles = { Default = { x = 1 } } } }
    local _, s2 = New()
    s2.Load(old)
    Check('what a file already holds stays', old.Options.Profiles.Default.x == 1)
end

-- [[ 4: the systems are the addon's choice ]] --
do
    local _, s = New()
    s.SetProfileSystems({ { Name = 'main', Section = 'Main' } })
    s.Declare('p.x', { Default = 1 })
    s.Declare('acc.x', { Default = 1, Scope = 'account' })
    local saved = {}
    s.Load(saved, 'Me - There')
    Check('one system', Keys(saved) == 'Account,Main' and s.CurrentProfile('main') == 'Default')
    s.Set('p.x', 2); s.Set('acc.x', 3)
    s.SetProfile('main', 'Alt')
    Check('a switch changes the profile setting only', s.Get('p.x') == 1 and s.Get('acc.x') == 3 and saved.Main.ProfileOf['Me - There'] == 'Alt')
    Check('WithDefaults with one system', select(2, s.WithDefaults(function() s.Set('p.x', 9); return s.Get('p.x') end)) == 9 and s.Get('p.x') == 1)

    local _, two = New()
    two.SetProfileSystems({ { Name = 'b', Section = 'B' }, { Name = 'a', Section = 'A' } })
    two.Declare('k', {})
    two.Declare('l', { System = 'a' })
    Check('the first named is the default', two.Declaration('k').System == 'b' and two.Declaration('l').System == 'a')
    Throws('an unknown system', 'unknown profile system c', two.Declare, 'm', { System = 'c' })
    Throws('a second call', 'comes once', two.SetProfileSystems, { { Name = 'c', Section = 'C' } })
    local _, late = New()
    late.Declare('k', {})
    Throws('after a Declare', 'comes once', late.SetProfileSystems, { { Name = 'c', Section = 'C' } })
    for what, list in pairs({
        ['no section'] = { { Name = 'a' } }, ['no name'] = { { Section = 'A' } },
        ['a name twice'] = { { Name = 'a', Section = 'A' }, { Name = 'a', Section = 'B' } },
        ['a section twice'] = { { Name = 'a', Section = 'A' }, { Name = 'b', Section = 'A' } },
        ['Account'] = { { Name = 'a', Section = 'Account' } }, ['Version'] = { { Name = 'a', Section = 'Version' } },
        ['MigrationFailed'] = { { Name = 'a', Section = 'MigrationFailed' } },
    }) do
        local _, bad = New()
        Throws('a bad system: ' .. what, 'a Name and a Section', bad.SetProfileSystems, list)
    end
    local _, none = New()
    none.SetProfileSystems({})
    none.Declare('k', {})
    Check('an empty list is no call', none.Declaration('k').Scope == 'account')
end

-- [[ 5 and 6: the runner ]] --
do
    local addon = New()
    local m = addon.Settings.Migrations
    local context = { AddonVersion = '1.0' }
    Check('no steps', m.Run({}, context) == 'current')
    local ran, breaks = {}, true
    m.Steps = {
        { Name = 'one', Run = function(sv, c) ran[#ran + 1] = 'one' .. c.AddonVersion; sv.Data = { From = sv.Old }; sv.Old = nil; return 1 end },
        { Name = 'two', Run = function() ran[#ran + 1] = 'two'; if breaks then error('broken') end return 0 end },
        { Name = 'three', Run = function() ran[#ran + 1] = 'three'; return 0 end },
    }
    local sv = { Old = 'x' }
    Check('stops at an error', m.Run(sv, context) == 'error' and table.concat(ran, ',') == 'one1.0,two')
    Check('Version stays at the last that passed', sv.Settings.Version == 1 and sv.Data.From == 'x' and sv.Old == nil)
    local record = sv.Settings.MigrationFailed
    Check('the record', record.Step == 2 and record.AddonVersion == '1.0' and record.Error:find('broken') and record.Error:find('traceback') and m.Failed == record)
    ran, breaks = {}, false
    Check('again at the next load', m.Run(sv, context) == 'migrated' and table.concat(ran, ',') == 'two,three')
    Check('a pass clears the record', sv.Settings.MigrationFailed == nil and m.Failed == nil and sv.Settings.Version == 3)
    ran = {}
    Check('then nothing runs', m.Run(sv, context) == 'current' and #ran == 0)
    local new = {}
    Check('a new install runs all', m.Run(new, context) == 'migrated' and new.Settings.Version == 3)
    ran = {}
    Check('a Version that is no number', m.Run({ Settings = { Version = 'x' } }, context) == 'migrated' and #ran == 3)
    ran = {}
    local newer = { Settings = { Version = 4, Account = { k = 1 } }, Old = 'x' }
    Check('a newer file', m.Run(newer, context) == 'newer' and #ran == 0 and newer.Settings.Version == 4 and newer.Settings.Account.k == 1 and newer.Old == 'x')

    m.Steps = { { Name = 'own', Own = function(t) if t.Wait then return 'waiting' end t.Settings.Version = 1; return 'migrated' end }, m.Steps[3] }
    ran = {}
    local own = { Wait = true }
    Check('an Own step stops the chain', m.Run(own, context) == 'waiting' and #ran == 0 and own.Settings.Version == nil)
    own.Wait = nil
    Check('and lets it go on', m.Run(own, context) == 'migrated' and own.Settings.Version == 2 and #ran == 1)
end

-- [[ 6: an owner and a newer format ]] --
do
    local addon = New()
    TestSaved = { Version = 3, Rules = { 'theirs' } }
    local owner = addon.SavedVariables.New({ Name = 'TestSaved', Label = 'test', FormatVersion = 2, Create = true, Keys = { Rules = 'Rules.lua' },
        Global = function() return TestSaved end, Assign = function(t) TestSaved = t end })
    owner.Load(TestSaved)
    owner.Table('Rules')[1] = 'ours'
    Check('a newer format is not touched', owner.Detached and TestSaved.Rules[1] == 'theirs' and owner.Get('Rules')[1] == 'ours')
    TestSaved = { Version = 2, Rules = { 'a' }, Stray = 1 }
    owner.Load(TestSaved)
    Check('its own format is live', owner.Get('Rules') == TestSaved.Rules and owner.Log[#owner.Log]:find('Stray') ~= nil)
    Throws('an undeclared key of an owner', 'undeclared key', owner.Get, 'Stray')
end

-- [[ What the code review found ]] --
do
    local addon, s = New()
    local function Owner(spec)
        spec.Name, spec.Label = 'TestSaved', 'test'
        spec.Global, spec.Assign = function() return TestSaved end, function(t) TestSaved = t end
        spec.Keys = { Rules = 'Rules.lua', Other = 'Rules.lua' }
        return addon.SavedVariables.New(spec)
    end
    TestSaved = nil
    local owner = Owner({ FormatVersion = 2, Unversioned = 1, Converts = 'all' })
    owner.Load(nil)
    owner.Table('Rules')[1] = 'mine'
    owner.Load(TestSaved)
    Check('a table the first write made is in the current format', TestSaved.Version == 2 and not owner.Detached and owner.Get('Rules')[1] == 'mine')
    TestSaved = nil
    owner.Load(nil)
    owner.Set('Other', 1)
    Check('also through Set', TestSaved.Version == 2)
    TestSaved = nil
    Owner({ FormatVersion = 2, Create = true }).Load(nil)
    local older = Owner({ FormatVersion = 1, Create = true })
    older.Load(TestSaved)
    Check('an older version leaves a newer first install alone', older.Detached)

    local breaks
    TestSaved = { Old = 1 }
    local waiting = Owner({ FormatVersion = 2, Unversioned = 1, Converts = { Rules = true }, Defaults = function(sv)
        if breaks then error('broken') end
        sv.Rules = sv.Rules or {}; sv.Other = sv.Other or 5
    end })
    waiting.Load(TestSaved)
    Check('no default for a key that waits', TestSaved.Rules == nil and TestSaved.Other == 5 and next(waiting.Get('Rules')) == nil)
    TestSaved, breaks = { Rules = { 'old' } }, true
    pcall(waiting.Load, TestSaved)
    Check('and it is back after an error', TestSaved.Rules[1] == 'old')

    s.SetProfileSystems({ { Name = 'main', Section = 'Main' } })
    s.Declare('k', { Default = 1 })
    local saved = {}
    s.Load(saved)
    for _, name in ipairs({ 'SetProfile', 'CopyProfile', 'DeleteProfile', 'ResetProfile' }) do
        Throws(name .. ' inside WithDefaults', 'inside WithDefaults', s.WithDefaults, function() s[name]('main', 'Alt') end)
    end
    Check('the profile stays', s.CurrentProfile('main') == 'Default' and next(saved.Main.ProfileOf) == nil)

    local a2, s2 = New()
    local m, seen, breaks2 = s2.Migrations, nil, true
    m.Steps = { { Name = 'one', Run = function() end }, { Name = 'two', Run = function(sv)
        seen = sv.Settings.MigrationFailed and sv.Settings.MigrationFailed.Touched
        sv.Settings = { MigrationFailed = sv.Settings.MigrationFailed }
        if breaks2 then error('broken') end
    end } }
    s2.Declare('a.on', { Default = true })
    local sv = {}
    m.Run(sv, {})
    Check('Version stays when the step replaced the table', sv.Settings.Version == 1)
    s2.Load(sv.Settings)
    s2.Set('a.on', false)
    m.Run(sv, {})
    Check('the retry knows what the player set', seen and seen['account:a.on'] == true)
    m.Run(sv, {})
    Check('also after a second failure', seen and seen['account:a.on'] == true)
end

-- [[ 7: two addons ]] --
do
    local a, sa = New()
    local b, sb = New()
    sa.SetProfileSystems({ { Name = 'main', Section = 'Main' } })
    sa.Declare('k', { Default = 1 }); sb.Declare('k', { Default = 2 })
    local savedA, savedB = {}, {}
    sa.Load(savedA); sb.Load(savedB)
    sa.Set('k', 5)
    a.Settings.Migrations.Steps[1] = { Name = 'x', Run = function() end }
    Check('two addons share nothing', sb.Get('k') == 2 and next(savedB.Account) == nil and savedB.Main == nil
        and #b.Settings.Migrations.Steps == 0 and a.SavedVariables ~= b.SavedVariables)
end

print(('%d passed, %d failed'):format(passed, failed))
os.exit(failed == 0 and 0 or 1)
