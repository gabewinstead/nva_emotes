RegisterNetEvent('nva_emotes:server:requestShared', function(targetSrc, sharedKey)
    local src = source
    if not targetSrc or not GetPlayerName(targetSrc) then return end
    if not EmoteData.Shared[sharedKey] then return end

    TriggerClientEvent('nva_emotes:client:receiveSharedRequest', targetSrc, src, sharedKey)
end)

RegisterNetEvent('nva_emotes:server:respondShared', function(senderSrc, sharedKey, accepted)
    local targetSrc = source
    if not senderSrc or not GetPlayerName(senderSrc) then return end
    if not EmoteData.Shared[sharedKey] then return end

    if accepted then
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
