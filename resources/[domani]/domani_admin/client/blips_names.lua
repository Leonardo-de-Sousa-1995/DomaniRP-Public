--- Blips / names no mapa (portado de qbx_adminmenu)

local showBlips = false
local showNames = false
local netCheck = false

local function refreshOverlays()
    local players = lib.callback.await('domani_admin:server:getPlayers', false)
    if not players then return end

    for _, player in pairs(players) do
        local playerId = GetPlayerFromServerId(player.id)
        if playerId == -1 then goto nextPlayer end

        local ped = GetPlayerPed(playerId)
        if ped == 0 then goto nextPlayer end

        local blip = GetBlipFromEntity(ped)
        local tag = CreateFakeMpGamerTag(ped, ('ID: %s | %s'):format(player.id, player.name), false, false, '', 0)
        SetMpGamerTagAlpha(tag, 0, 255)
        SetMpGamerTagAlpha(tag, 2, 255)
        SetMpGamerTagAlpha(tag, 4, 255)
        SetMpGamerTagAlpha(tag, 6, 255)
        SetMpGamerTagHealthBarColour(tag, 25)

        if showNames then
            SetMpGamerTagVisibility(tag, 0, true)
            SetMpGamerTagVisibility(tag, 2, true)
            SetMpGamerTagVisibility(tag, 4, NetworkIsPlayerTalking(playerId))
            SetMpGamerTagVisibility(tag, 6, GetPlayerInvincible(playerId))
        else
            SetMpGamerTagVisibility(tag, 0, false)
            SetMpGamerTagVisibility(tag, 2, false)
            SetMpGamerTagVisibility(tag, 4, false)
            SetMpGamerTagVisibility(tag, 6, false)
            RemoveMpGamerTag(tag)
        end

        if showBlips then
            if not DoesBlipExist(blip) then
                blip = AddBlipForEntity(ped)
                SetBlipSprite(blip, 1)
                ShowHeadingIndicatorOnBlip(blip, true)
            end

            local veh = GetVehiclePedIsIn(ped, false)
            if veh ~= 0 then
                SetBlipSprite(blip, 225)
                ShowHeadingIndicatorOnBlip(blip, true)
                SetBlipRotation(blip, math.ceil(GetEntityHeading(veh)))
            else
                SetBlipSprite(blip, 1)
                ShowHeadingIndicatorOnBlip(blip, true)
                SetBlipRotation(blip, math.ceil(GetEntityHeading(ped)))
            end

            SetBlipNameToPlayerName(blip, playerId)
            SetBlipScale(blip, 0.85)

            if not IsPauseMenuActive() then
                local x1, y1 = table.unpack(GetEntityCoords(cache.ped, true))
                local x2, y2 = table.unpack(GetEntityCoords(ped, true))
                local distance = (math.floor(math.abs(math.sqrt((x1 - x2) * (x1 - x2) + (y1 - y2) * (y1 - y2))) / -1)) + 900
                distance = distance < 0 and 0 or distance > 255 and 255 or distance
                SetBlipAlpha(blip, distance)
            else
                SetBlipAlpha(blip, 255)
            end
        elseif DoesBlipExist(blip) then
            RemoveBlip(blip)
        end

        ::nextPlayer::
    end
end

local function setBlips(active)
    showBlips = active == true
    netCheck = showBlips or showNames
    lib.notify({
        title = 'Domani Admin',
        description = showBlips and 'Blips ativados' or 'Blips desativados',
        type = showBlips and 'success' or 'inform',
    })
    if netCheck then refreshOverlays() end
end

local function setNames(active)
    showNames = active == true
    netCheck = showBlips or showNames
    lib.notify({
        title = 'Domani Admin',
        description = showNames and 'Nomes ativados' or 'Nomes desativados',
        type = showNames and 'success' or 'inform',
    })
    if netCheck then refreshOverlays() end
end

RegisterNetEvent('domani_admin:client:blips', function()
    if GetInvokingResource() then return end
    setBlips(not showBlips)
end)

RegisterNetEvent('domani_admin:client:names', function()
    if GetInvokingResource() then return end
    setNames(not showNames)
end)

RegisterNetEvent('qbx_admin:client:blips', function()
    if GetInvokingResource() then return end
    setBlips(not showBlips)
end)

RegisterNetEvent('qbx_admin:client:names', function()
    if GetInvokingResource() then return end
    setNames(not showNames)
end)

CreateThread(function()
    while true do
        Wait(1000)
        if netCheck then
            refreshOverlays()
        end
    end
end)
