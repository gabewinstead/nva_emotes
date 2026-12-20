-- Shared emotes: the server remembers every request it sends, so a player can only "accept"
-- a request that was really made to them, and only while both players are close together.
local Pending = {}      -- [targetSrc] = { sender = src, key = sharedKey, expires = ms }
local LastRequest = {}  -- [src] = GetGameTimer() of their last request

local MAX_DISTANCE = 5.0
local REQUEST_COOLDOWN_MS = 3000

local function Close(a, b)
    local pa, pb = GetPlayerPed(a), GetPlayerPed(b)
    if not pa or pa == 0 or not pb or pb == 0 then return false end
    return #(GetEntityCoords(pa) - GetEntityCoords(pb)) <= MAX_DISTANCE
end

RegisterNetEvent('nva_emotes:server:requestShared', function(targetSrc, sharedKey)
    local src = source
    targetSrc = tonumber(targetSrc)
    if not targetSrc or targetSrc == src or not GetPlayerName(targetSrc) then return end
    if not EmoteData.Shared[sharedKey] then return end

    local now = GetGameTimer()
    if LastRequest[src] and now - LastRequest[src] < REQUEST_COOLDOWN_MS then return end
    LastRequest[src] = now

    if not Close(src, targetSrc) then
        TriggerClientEvent('nva_lib:notify', src, { title = 'Shared Emotes', type = 'error', message = 'That player is too far away.' })
        return
    end

    Pending[targetSrc] = { sender = src, key = sharedKey, expires = now + ((Config.SharedTimeout or 10) + 2) * 1000 }
    TriggerClientEvent('nva_emotes:client:receiveSharedRequest', targetSrc, src, sharedKey)
end)

RegisterNetEvent('nva_emotes:server:respondShared', function(senderSrc, sharedKey, accepted)
    local targetSrc = source
    senderSrc = tonumber(senderSrc)
    local req = Pending[targetSrc]
    -- only an answer to the request this player was actually sent
    if not req or req.sender ~= senderSrc or req.key ~= sharedKey or GetGameTimer() > req.expires then return end
    Pending[targetSrc] = nil
    if not GetPlayerName(senderSrc) or not EmoteData.Shared[sharedKey] then return end

    if accepted then
        if not Close(senderSrc, targetSrc) then
            TriggerClientEvent('nva_lib:notify', targetSrc, { title = 'Shared Emotes', type = 'error', message = 'You are too far apart.' })
            return
        end
        TriggerClientEvent('nva_emotes:client:playSharedEmote', senderSrc, targetSrc, sharedKey, true)
        TriggerClientEvent('nva_emotes:client:playSharedEmote', targetSrc, senderSrc, sharedKey, false)
    else
        TriggerClientEvent('nva_lib:notify', senderSrc, {
            title = 'Shared Emotes',
            type = 'warning',
            message = 'Shared emote request was declined.',
        })
    end
end)

AddEventHandler('playerDropped', function()
    local src = source
    Pending[src] = nil
    LastRequest[src] = nil
    for target, req in pairs(Pending) do
        if req.sender == src then Pending[target] = nil end
    end
end)
