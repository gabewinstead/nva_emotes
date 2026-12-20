local IsPlayingEmote = false
local HandsUpActive = false
local ActiveProps = {}
local Favorites = {}
local PendingSharedRequest = nil


local function LoadFavorites()
    local raw = GetResourceKvpString('nva_emotes:favorites')
    if raw and raw ~= '' then
        Favorites = json.decode(raw) or {}
    end
end

local function SaveFavorites()
    SetResourceKvp('nva_emotes:favorites', json.encode(Favorites))
end

local function ToggleFavorite(cmd)
    if Favorites[cmd] then
        Favorites[cmd] = nil
        NvaUI.Notify({ title = 'Emotes', type = 'info', message = ('Removed [/%s %s] from favorites.'):format(Config.EmoteCommand, cmd) })
    else
        Favorites[cmd] = true
        NvaUI.Notify({ title = 'Emotes', type = 'success', message = ('Added [/%s %s] to favorites.'):format(Config.EmoteCommand, cmd) })
    end
    SaveFavorites()
end

local function ApplyWalkStyle(clipset, silent)
    local ped = PlayerPedId()
    if not clipset then
        ResetPedMovementClipset(ped, 0.25)
        DeleteResourceKvp('nva_emotes:walk')
        if not silent then
            NvaUI.Notify({ title = 'Walk Style', type = 'info', message = 'Walk style reset to default.' })
        end
        return
    end

    RequestAnimSet(clipset)
    local timeout = GetGameTimer() + 2000
    while not HasAnimSetLoaded(clipset) and GetGameTimer() < timeout do
        Wait(10)
    end
    if HasAnimSetLoaded(clipset) then
        SetPedMovementClipset(ped, clipset, 0.25)
        if Config.PersistWalkMood then
            SetResourceKvp('nva_emotes:walk', clipset)
        end
        if not silent then
            NvaUI.Notify({ title = 'Walk Style', type = 'success', message = 'Walk style updated.' })
        end
    end
end

local function ApplyFacialMood(anim, silent)
    local ped = PlayerPedId()
    if not anim then
        ClearFacialIdleAnimOverride(ped)
        DeleteResourceKvp('nva_emotes:mood')
        if not silent then
            NvaUI.Notify({ title = 'Facial Mood', type = 'info', message = 'Facial expression reset to default.' })
        end
        return
    end

    SetFacialIdleAnimOverride(ped, anim, 0)
    if Config.PersistWalkMood then
        SetResourceKvp('nva_emotes:mood', anim)
    end
    if not silent then
        NvaUI.Notify({ title = 'Facial Mood', type = 'success', message = 'Facial expression updated.' })
    end
end

-- =============================================================================
-- PROP ATTACHMENT, HANDS-UP & EMOTE PLAYBACK ENGINE
-- =============================================================================
local function CleanupProps()
    for i = #ActiveProps, 1, -1 do
        local obj = ActiveProps[i]
        if DoesEntityExist(obj) then
            DetachEntity(obj, true, true)
            DeleteObject(obj)
        end
        ActiveProps[i] = nil
    end
end

local function AttachEmoteProp(propData)
    if not propData or not propData.model then return end
    local hash = type(propData.model) == 'number' and propData.model or GetHashKey(propData.model)
    if not IsModelInCdimage(hash) then return end

    RequestModel(hash)
    local timeout = GetGameTimer() + 2500
    while not HasModelLoaded(hash) and GetGameTimer() < timeout do
        Wait(10)
    end
    if not HasModelLoaded(hash) then return end

    local ped = PlayerPedId()
    local coords = GetEntityCoords(ped)
    local obj = CreateObject(hash, coords.x, coords.y, coords.z + 0.2, true, true, false)
    local boneIdx = GetPedBoneIndex(ped, propData.bone or 28422)
    local pos = propData.pos or vector3(0.0, 0.0, 0.0)
    local rot = propData.rot or vector3(0.0, 0.0, 0.0)

    AttachEntityToEntity(obj, ped, boneIdx, pos.x, pos.y, pos.z, rot.x, rot.y, rot.z, true, true, false, true, 1, true)
    SetModelAsNoLongerNeeded(hash)
    ActiveProps[#ActiveProps + 1] = obj
end

local function StopHandsUp()
    if not HandsUpActive then return end
    HandsUpActive = false
    StopAnimTask(PlayerPedId(), 'missminuteman_1ig_2', 'handsup_base', 3.0)
end

local function CancelEmote()
    CleanupProps()
    if HandsUpActive then
        StopHandsUp()
    end
    if not IsPlayingEmote then return end
    IsPlayingEmote = false
    ClearPedTasks(PlayerPedId())
end

local function ToggleHandsUp()
    local ped = PlayerPedId()
    if IsEntityDead(ped) or IsPedRagdoll(ped) then return end

    if HandsUpActive then
        StopHandsUp()
        return
    end

    if IsPlayingEmote then
        CancelEmote()
    end

    if Config.DisarmOnEmote then
        SetCurrentPedWeapon(ped, `WEAPON_UNARMED`, true)
    end

    local dict = 'missminuteman_1ig_2'
    RequestAnimDict(dict)
    local timeout = GetGameTimer() + 2000
    while not HasAnimDictLoaded(dict) and GetGameTimer() < timeout do
        Wait(10)
    end
    if not HasAnimDictLoaded(dict) then return end

    -- Flag 49 = Upper-body loop so player can still walk/sprint freely
    TaskPlayAnim(ped, dict, 'handsup_base', 4.0, -4.0, -1, 49, 0.0, false, false, false)
    RemoveAnimDict(dict)
    HandsUpActive = true
end

local function PlayEmote(cmd)
    -- accepts a command name, or an emote table
    local emote = type(cmd) == 'table' and cmd or nil
    if not emote then
        cmd = tostring(cmd or ''):lower()
        emote = EmoteData.Emotes[cmd]
    end
    if not emote then
        NvaUI.Notify({ title = 'Emotes', type = 'error', message = ('Unknown emote [%s].'):format(cmd) })
        return false
    end

    local ped = PlayerPedId()
    if IsEntityDead(ped) or IsPedRagdoll(ped) then return false end
    if not Config.AllowInVehicle and IsPedInAnyVehicle(ped, false) then
        NvaUI.Notify({ title = 'Emotes', type = 'error', message = 'Exit your vehicle to play this emote.' })
        return false
    end

    CancelEmote()

    if Config.DisarmOnEmote then
        SetCurrentPedWeapon(ped, `WEAPON_UNARMED`, true)
    end

    -- Support native
    if emote.scenario then
        TaskStartScenarioInPlace(ped, emote.scenario, 0, true)
        IsPlayingEmote = true
        return true
    end

    local dict, anim = emote[1], emote[2]
    RequestAnimDict(dict)
    local timeout = GetGameTimer() + 2500
    while not HasAnimDictLoaded(dict) and GetGameTimer() < timeout do
        Wait(10)
    end
    if not HasAnimDictLoaded(dict) then
        NvaUI.Notify({ title = 'Emotes', type = 'error', message = 'Animation dictionary failed to load.' })
        return false
    end

    local flag = 0
    if emote.loop and emote.move then
        flag = 49
    elseif emote.loop then
        flag = 1
    elseif emote.move then
        flag = 48
    end

    TaskPlayAnim(ped, dict, anim, 3.0, 3.0, emote.duration or -1, emote.flag or flag, 0.0, false, false, false)
    RemoveAnimDict(dict)

    if emote.prop then AttachEmoteProp(emote.prop) end
    if emote.prop2 then AttachEmoteProp(emote.prop2) end

    IsPlayingEmote = true
    return true
end

AddEventHandler('onResourceStop', function(res)
    if res == GetCurrentResourceName() then
        CancelEmote()
    end
end)

-- =============================================================================
-- SHARED TWO-PLAYER EMOTES
-- =============================================================================
local function GetClosestPlayer(maxDist)
    local myPed = PlayerPedId()
    local myCoords = GetEntityCoords(myPed)
    local bestSrc, bestDist = nil, maxDist

    for _, playerId in ipairs(GetActivePlayers()) do
        if playerId ~= PlayerId() then
            local dist = #(myCoords - GetEntityCoords(GetPlayerPed(playerId)))
            if dist < bestDist then
                bestDist = dist
                bestSrc = GetPlayerServerId(playerId)
            end
        end
    end
    return bestSrc
end

RegisterNetEvent('nva_emotes:client:receiveSharedRequest', function(senderSrc, sharedKey)
    local shared = EmoteData.Shared[sharedKey]
    if not shared or PendingSharedRequest then return end

    PendingSharedRequest = { sender = senderSrc, key = sharedKey }
    NvaUI.Notify({
        title = 'Shared Emote Request',
        tag = shared.label,
        type = 'info',
        duration = Config.SharedTimeout * 1000,
        message = ('Press ~g~[Y]~s~ to accept [%s] or ~r~[N]~s~ to decline.'):format(shared.label),
    })

    CreateThread(function()
        local deadline = GetGameTimer() + (Config.SharedTimeout * 1000)
        while PendingSharedRequest and GetGameTimer() < deadline do
            Wait(0)
            if IsControlJustPressed(0, 246) then -- Y
                local req = PendingSharedRequest
                PendingSharedRequest = nil
                TriggerServerEvent('nva_emotes:server:respondShared', req.sender, req.key, true)
                return
            elseif IsControlJustPressed(0, 249) then -- N
                local req = PendingSharedRequest
                PendingSharedRequest = nil
                TriggerServerEvent('nva_emotes:server:respondShared', req.sender, req.key, false)
                return
            end
        end
        PendingSharedRequest = nil
    end)
end)

RegisterNetEvent('nva_emotes:client:playSharedEmote', function(partnerSrc, sharedKey, isSender)
    local shared = EmoteData.Shared[sharedKey]
    if not shared then return end

    CancelEmote()
    local ped = PlayerPedId()
    local partnerIdx = GetPlayerFromServerId(partnerSrc)

    if not isSender and partnerIdx ~= -1 then
        local partnerPed = GetPlayerPed(partnerIdx)
        local off = shared.offset or vector3(0.0, 0.9, 0.0)
        local worldPos = GetOffsetFromEntityInWorldCoords(partnerPed, off.x, off.y, off.z)
        SetEntityCoordsNoOffset(ped, worldPos.x, worldPos.y, worldPos.z, false, false, false)
SetEntityHeading(ped, (GetEntityHeading(partnerPed) + (shared.heading or 180.0)) % 360.0)
end
local animData = isSender and shared.sender or shared.target
RequestAnimDict(animData.dict)
local loadDeadline = GetGameTimer() + 5000
while not HasAnimDictLoaded(animData.dict) do
    if GetGameTimer() > loadDeadline then return end -- animation missing on this game build
    Wait(10)
end
TaskPlayAnim(ped, animData.dict, animData.anim, 3.0, 3.0, -1, animData.loop and 1 or 0, 0.0, false, false, false)
RemoveAnimDict(animData.dict)
IsPlayingEmote = true
end)
-- =============================================================================
-- NVA_LIB MENU STRUCTURE (RIGHT SIDE, CLEAN PILL BADGES)
-- =============================================================================
local Pos = Config.MenuPosition or 'right'
local function NewMenu(title, subtitle) return NvaUI.Menu(title, subtitle, { position = Pos }) end

local MainMenu = NewMenu('NVA EMOTES', 'Enter plays, Right arrow favorites')
local FavoritesMenu = NewMenu('FAVORITES', 'Left arrow removes')
local EmotesMenu = NewMenu('EMOTES', 'Enter plays, Right arrow favorites')
local DancesMenu = NewMenu('DANCES', 'Enter plays, Right arrow favorites')
local PropsMenu = NewMenu('PROP EMOTES', 'Enter plays, Right arrow favorites')
local SharedMenu = NewMenu('SHARED EMOTES', 'With the closest player')
local StyleMenu = NewMenu('STYLE', 'Walks and expressions')
local WalksMenu = NewMenu('WALK STYLES', 'Saved between sessions')
local MoodsMenu = NewMenu('EXPRESSIONS', 'Saved between sessions')

-- Hides emotes whose animations don't exist on this game build
local function IsAvailable(e)
    return e.scenario ~= nil or DoesAnimDictExist(e[1])
end

-- One row per emote: Enter plays, Right adds to favorites, Left removes
local function AddEmoteRow(menu, cmd, e)
    menu:List(e[3] or cmd, ('/%s %s'):format(Config.EmoteCommand, cmd), { '-', 'FAV' }, Favorites[cmd] and 2 or 1,
        function(index)
            if (index == 2) ~= (Favorites[cmd] == true) then ToggleFavorite(cmd) end
        end,
        function() PlayEmote(cmd) end)
end

local function AddEmoteRows(menu, filter)
    local list = {}
    for cmd, e in pairs(EmoteData.Emotes) do
        if filter(cmd, e) and IsAvailable(e) then
            list[#list + 1] = { cmd = cmd, data = e, label = (e[3] or cmd):lower() }
        end
    end
    table.sort(list, function(x, y)
        if x.label == y.label then return x.cmd < y.cmd end
        return x.label < y.label
    end)
    for _, item in ipairs(list) do AddEmoteRow(menu, item.cmd, item.data) end
    return #list
end

-- Everything that isn't a dance or a prop emote goes under Emotes
local function GroupOf(e)
    if e.category == 'Dances' or e.category == 'Props' then return e.category end
    return 'Emotes'
end

EmotesMenu.onOpen = function()
    EmotesMenu:Clear()
    EmotesMenu:Submenu('~b~Shared Emotes', 'Two-player animations.', SharedMenu)
    AddEmoteRows(EmotesMenu, function(_, e) return GroupOf(e) == 'Emotes' end)
end

DancesMenu.onOpen = function()
    DancesMenu:Clear()
    AddEmoteRows(DancesMenu, function(_, e) return GroupOf(e) == 'Dances' end)
end

PropsMenu.onOpen = function()
    PropsMenu:Clear()
    AddEmoteRows(PropsMenu, function(_, e) return GroupOf(e) == 'Props' end)
end

FavoritesMenu.onOpen = function()
    FavoritesMenu:Clear()
    if AddEmoteRows(FavoritesMenu, function(cmd) return Favorites[cmd] end) == 0 then
        FavoritesMenu:Button('~c~No favorites yet', { description = 'Press Right on any emote to add it.', disabled = true })
    end
end

local function OpenSearchResults(query)
    query = query:lower()
    local results = NewMenu('SEARCH', query)
    local found = AddEmoteRows(results, function(cmd, e)
        return cmd:find(query, 1, true) or (e[3] or cmd):lower():find(query, 1, true)
    end)
    if found == 0 then results:Button('~c~No matching emotes', { disabled = true }) end
    NvaUI.Open(results)
end

SharedMenu.onOpen = function()
    SharedMenu:Clear()
    local keys = {}
    for k in pairs(EmoteData.Shared) do keys[#keys + 1] = k end
    table.sort(keys)
    for _, k in ipairs(keys) do
        local s = EmoteData.Shared[k]
        SharedMenu:Button(s.label, 'Send a request to the closest player.', function()
            local target = GetClosestPlayer(Config.SharedMaxDist)
            if not target then
                NvaUI.Notify({ title = 'Shared Emotes', type = 'error', message = 'No player nearby.' })
                return
            end
            TriggerServerEvent('nva_emotes:server:requestShared', target, k)
            NvaUI.Notify({ title = 'Shared Emotes', type = 'info', message = ('Sent [%s] request to Player #%d.'):format(s.label, target) })
        end)
    end
end

WalksMenu.onOpen = function()
    WalksMenu:Clear()
    for _, w in ipairs(EmoteData.Walks) do
        WalksMenu:Button(w.label, ('/%s %s'):format(Config.WalkCommand, w.id), function()
            ApplyWalkStyle(w.clipset, false)
        end)
    end
end

MoodsMenu.onOpen = function()
    MoodsMenu:Clear()
    for _, mood in ipairs(EmoteData.Moods) do
        MoodsMenu:Button(mood.label, ('/%s %s'):format(Config.MoodCommand, mood.id), function()
            ApplyFacialMood(mood.anim, false)
        end)
    end
end

StyleMenu:Submenu('Walk Styles', 'How your character moves.', WalksMenu)
StyleMenu:Submenu('Expressions', 'Your character\'s face.', MoodsMenu)

MainMenu:Button('~b~Search', 'Find an emote by name.', function()
    NvaUI.Input({ title = 'Search Emotes', placeholder = 'e.g. dance, coffee, sit', maxLength = 32 }, function(text)
        if text and text ~= '' then OpenSearchResults(text) end
    end)
end)
MainMenu:Submenu('Favorites', 'Your saved emotes.', FavoritesMenu)
MainMenu:Submenu('Emotes', 'Gestures, poses, sitting and shared.', EmotesMenu)
MainMenu:Submenu('Dances', 'All dances.', DancesMenu)
MainMenu:Submenu('Props', 'Emotes holding an item.', PropsMenu)
MainMenu:Submenu('Style', 'Walk styles and expressions.', StyleMenu)

-- =============================================================================
-- COMMANDS, SMART X KEYBIND & STARTUP RESTORE
-- =============================================================================
NvaUI.Keybind(Config.MenuCommand, 'Open NVA Emote Menu', Config.MenuKeybind, function()
NvaUI.Toggle(MainMenu)
end)
NvaUI.Keybind(Config.HandsUpCommand, 'Hands Up / Cancel Emote', Config.HandsUpKeybind, function()
local ped = PlayerPedId()
if IsEntityPlayingAnim(ped, 'missminuteman_1ig_2', 'handsup_base', 3) then
StopAnimTask(ped, 'missminuteman_1ig_2', 'handsup_base', 3.0)
ClearPedSecondaryTask(ped)
CleanupProps()
HandsUpActive = false
IsPlayingEmote = false
return
end
HandsUpActive = false
if IsPlayingEmote or HandsUpActive then
CancelEmote()
else
ToggleHandsUp()
end
end)
RegisterCommand('hu', function()
ToggleHandsUp()
end, false)
RegisterCommand('emotes', function()
NvaUI.Toggle(MainMenu)
end, false)
RegisterCommand(Config.CancelCommand, function()
CancelEmote()
end, false)
RegisterCommand('ec', function()
CancelEmote()
end, false)
RegisterCommand(Config.EmoteCommand, function(_, args)
if args[1] then
PlayEmote(args[1])
else
NvaUI.Open(MainMenu)
end
end, false)
RegisterCommand(Config.WalkCommand, function(_, args)
local target = (args[1] or ''):lower()
for _, w in ipairs(EmoteData.Walks) do
if w.id == target then
ApplyWalkStyle(w.clipset, false)
return
end
end
NvaUI.Open(WalksMenu)
end, false)
RegisterCommand(Config.MoodCommand, function(_, args)
local target = (args[1] or ''):lower()
for _, m in ipairs(EmoteData.Moods) do
if m.id == target then
ApplyFacialMood(m.anim, false)
return
end
end
NvaUI.Open(MoodsMenu)
end, false)
CreateThread(function()
LoadFavorites()
while not NetworkIsSessionStarted() do
Wait(250)
end
Wait(1500)
if Config.PersistWalkMood then
local savedWalk = GetResourceKvpString('nva_emotes:walk')
if savedWalk and savedWalk ~= '' then
ApplyWalkStyle(savedWalk, true)
end
local savedMood = GetResourceKvpString('nva_emotes:mood')
if savedMood and savedMood ~= '' then
ApplyFacialMood(savedMood, true)
end
end
end)
exports('PlayEmote', PlayEmote)
exports('CancelEmote', CancelEmote)
exports('ToggleHandsUp', ToggleHandsUp)
exports('IsPlayingEmote', function() return IsPlayingEmote or HandsUpActive end)