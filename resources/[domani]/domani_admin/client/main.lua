local wallEnabled = false
local players = {}

local WallConfig = require 'config.wall'
local StreamerConfig = require 'config.streamer'
local WALL_MAX_DISTANCE = WallConfig.maxDistance or 120.0
local STREAMER_COLOR = StreamerConfig.wallColor or { r = 180, g = 80, b = 255 }

local WEAPON_LABELS = {
    [`WEAPON_UNARMED`] = 'Sem Arma',
    [`WEAPON_PISTOL`] = 'Pistola',
    [`WEAPON_COMBATPISTOL`] = 'Pistola Combate',
    [`WEAPON_APPISTOL`] = 'Pistola AP',
    [`WEAPON_SMG`] = 'SMG',
    [`WEAPON_MICROSMG`] = 'Micro SMG',
    [`WEAPON_ASSAULTSMG`] = 'SMG Assalto',
    [`WEAPON_ASSAULTRIFLE`] = 'AK',
    [`WEAPON_CARBINERIFLE`] = 'Carabina',
    [`WEAPON_SPECIALCARBINE`] = 'Carabina Especial',
    [`WEAPON_ADVANCEDRIFLE`] = 'Rifle Avançado',
    [`WEAPON_MG`] = 'Metralhadora',
    [`WEAPON_COMBATMG`] = 'Combat MG',
    [`WEAPON_SNIPERRIFLE`] = 'Sniper',
    [`WEAPON_HEAVYSNIPER`] = 'Sniper Pesado',
    [`WEAPON_PUMPSHOTGUN`] = 'Shotgun',
    [`WEAPON_SAWNOFFSHOTGUN`] = 'Shotgun Serrada',
    [`WEAPON_BULLPUPSHOTGUN`] = 'Shotgun Bullpup',
    [`WEAPON_STUNGUN`] = 'Taser',
    [`WEAPON_GRENADE`] = 'Granada',
    [`WEAPON_STICKYBOMB`] = 'C4',
    [`WEAPON_MOLOTOV`] = 'Molotov',
}

local function notify(description, ntype)
    lib.notify({ title = 'Domani Admin', description = description, type = ntype or 'inform' })
end

local function setWallActive(active)
    wallEnabled = active == true
    LocalPlayer.state:set('adminWallActive', wallEnabled, false)

    if not wallEnabled then
        SetRadarBigmapEnabled(false, false)
        SetBigmapActive(false, false)
    end
end

local function getPlayerData(serverId)
    return players[tostring(serverId)] or players[serverId]
end

local function normalizeText(value, fallback)
    value = tostring(value or '')
    if value == '' then return fallback or '-' end
    return value
end

local function buildJobText(data)
    local jobName = normalizeText(data.jobLabel or data.jobName, 'Desempregado')
    if jobName == 'Desempregado' then return jobName end

    local rank = data.jobRank
    if rank and rank ~= '' and rank ~= '0' and rank ~= '-' then
        return ('%s %s'):format(jobName, rank)
    end
    return jobName
end

local function buildStaffText(data)
    if not data.staffLabel or data.staffLabel == '' then return '' end
    if data.staffActive then
        return (' | STAFF: %s'):format(data.staffLabel)
    end
    return (' | STAFF: %s (off)'):format(data.staffLabel)
end

local function buildWallSpecialText(data)
    local items = {}
    if data.wallActive then items[#items + 1] = 'WALL' end
    if data.streamerLive then items[#items + 1] = data.streamerLabel or 'STREAMER' end
    if #items == 0 then return '-' end
    return table.concat(items, ' / ')
end

local function getWeaponLabel(hash)
    return WEAPON_LABELS[hash] or 'Arma'
end

local function getWallScale(distance)
    if distance <= 8.0 then return 0.30 end
    if distance <= 18.0 then return 0.27 end
    if distance <= 35.0 then return 0.24 end
    if distance <= 60.0 then return 0.21 end
    if distance <= 90.0 then return 0.19 end
    return 0.17
end

RegisterNetEvent('domani_admin:client:toggleWall', function()
    setWallActive(not wallEnabled)
    TriggerServerEvent('domani_admin:server:setWallState', wallEnabled)

    if wallEnabled then
        notify('Wall ativado.', 'success')
        DisplayRadar(true)
        SetRadarBigmapEnabled(true, false)
    else
        notify('Wall desativado.', 'inform')
    end
end)

RegisterNetEvent('domani_admin:client:forceWallOff', function()
    if not wallEnabled then return end
    setWallActive(false)
end)

RegisterNetEvent('domani_admin:client:updateWallPlayers', function(data)
    players = type(data) == 'table' and data or {}
end)

RegisterNetEvent('domani_admin:client:staffModeOff', function()
    if not wallEnabled then return end
    setWallActive(false)
    TriggerServerEvent('domani_admin:server:setWallState', false)
end)

local function drawWallTextColored(screenX, screenY, text, scale, r, g, b, a)
    SetTextFont(4)
    SetTextProportional(1)
    SetTextScale(0.0, scale or 0.25)
    SetTextColour(r or 255, g or 225, b or 115, a or 255)
    SetTextCentre(true)
    SetTextDropshadow(1, 0, 0, 0, 255)
    SetTextEdge(2, 0, 0, 0, 255)
    SetTextDropShadow()
    SetTextOutline()
    SetTextEntry('STRING')
    AddTextComponentString(text)
    DrawText(screenX, screenY)
end

local function drawWallText(screenX, screenY, text, scale)
    drawWallTextColored(screenX, screenY, text, scale, 255, 225, 115, 255)
end

local function drawWallBlock(x, y, z, topLine, midLine, bottomLine, scale, streamerLine)
    local onScreen, screenX, screenY = World3dToScreen2d(x, y, z)
    if not onScreen then return end

    local gap = 0.019
    local line = 0

    drawWallText(screenX, screenY, topLine, scale)

    if streamerLine then
        line = line + 1
        drawWallTextColored(
            screenX,
            screenY + gap * line,
            streamerLine,
            scale * 0.85,
            STREAMER_COLOR.r,
            STREAMER_COLOR.g,
            STREAMER_COLOR.b,
            255
        )
    end

    drawWallText(screenX, screenY + gap * (line + 1), midLine, scale * 0.82)
    drawWallText(screenX, screenY + gap * (line + 2), bottomLine, scale * 0.82)
end

CreateThread(function()
    while true do
        if not wallEnabled then
            Wait(1000)
        else
            DisplayRadar(true)
            SetRadarBigmapEnabled(true, false)

            local myCoords = GetEntityCoords(cache.ped)
            local myServerId = cache.serverId
            local drewAny = false

            for _, player in ipairs(GetActivePlayers()) do
                if NetworkIsPlayerActive(player) then
                    local serverId = GetPlayerServerId(player)
                    if serverId ~= myServerId then
                        local ped = GetPlayerPed(player)
                        if ped ~= 0 and DoesEntityExist(ped) then
                            local coords = GetEntityCoords(ped)
                            local distance = #(coords - myCoords)

                            if distance <= WALL_MAX_DISTANCE then
                                local data = getPlayerData(serverId) or {
                                    id = tostring(serverId),
                                    name = GetPlayerName(player) or 'Desconhecido',
                                    jobLabel = 'Desempregado',
                                    cityHours = '0h',
                                }

                                local health = GetEntityHealth(ped) - 100
                                health = math.max(0, math.min(100, health))
                                local armour = GetPedArmour(ped) or 0
                                local invisible = IsEntityVisible(ped) and 'Não' or 'Sim'
                                local weaponName = getWeaponLabel(GetSelectedPedWeapon(ped))
                                local scale = getWallScale(distance)

                                local top = ('[%s] %s | %s%s'):format(
                                    normalizeText(data.id or data.citizenid, serverId),
                                    normalizeText(data.name, 'Desconhecido'),
                                    buildJobText(data),
                                    buildStaffText(data)
                                )

                                local mid = ('SOURCE: %s | %s NA CIDADE | %s | %s'):format(
                                    serverId,
                                    normalizeText(data.cityHours, '0h'),
                                    buildWallSpecialText(data),
                                    weaponName
                                )

                                local gangText = data.gangLabel and data.gangLabel ~= '-' and (' | GANG: %s'):format(data.gangLabel) or ''
                                local bottom = ('HP: %s | COLETE: %s | INVIS: %s | DIST: %sm%s'):format(
                                    health,
                                    armour,
                                    invisible,
                                    math.floor(distance),
                                    gangText
                                )

                                local streamerLine = data.streamerLive and (data.streamerLabel or 'Streamer em Live') or nil
                                drawWallBlock(coords.x, coords.y, coords.z + 1.15, top, mid, bottom, scale, streamerLine)
                                drewAny = true
                            end
                        end
                    end
                end
            end

            Wait(drewAny and 0 or 250)
        end
    end
end)

local GuardConfig = require 'config.guards'

local function deleteVehicleEntity(veh)
    if veh == 0 or not DoesEntityExist(veh) then return false end
    SetEntityAsMissionEntity(veh, true, true)
    DeleteVehicle(veh)
    return true
end

RegisterNetEvent('domani_admin:client:deleteVehicle', function()
    local ped = cache.ped
    local pedCoords = GetEntityCoords(ped)
    local maxDistance = GuardConfig.maxDvSingleRadius or 10.0
    local deleted = 0

    local current = GetVehiclePedIsIn(ped, false)
    if current ~= 0 then
        if deleteVehicleEntity(current) then
            deleted = 1
        end
    else
        local nearest = 0
        local nearestDist = maxDistance + 1.0
        local vehicles = GetGamePool('CVehicle')

        for i = 1, #vehicles do
            local veh = vehicles[i]
            if DoesEntityExist(veh) then
                local dist = #(GetEntityCoords(veh) - pedCoords)
                if dist <= maxDistance and dist < nearestDist then
                    nearestDist = dist
                    nearest = veh
                end
            end
        end

        if nearest ~= 0 and deleteVehicleEntity(nearest) then
            deleted = 1
        end
    end

    TriggerServerEvent('domani_admin:server:dvResult', 'single', maxDistance, deleted)
end)

RegisterNetEvent('domani_admin:client:deleteVehicleArea', function(radius)
    local pedCoords = GetEntityCoords(cache.ped)
    local deleted = 0
    radius = tonumber(radius) or GuardConfig.maxDvSingleRadius

    local vehicles = GetGamePool('CVehicle')
    for i = 1, #vehicles do
        local veh = vehicles[i]
        if DoesEntityExist(veh) and #(GetEntityCoords(veh) - pedCoords) <= radius then
            if deleteVehicleEntity(veh) then
                deleted = deleted + 1
            end
        end
    end

    TriggerServerEvent('domani_admin:server:dvResult', 'area', radius, deleted)
end)

RegisterNetEvent('domani_admin:client:fixVehicle', function()
    local ped = PlayerPedId()
    local veh = GetVehiclePedIsIn(ped, false)
    if veh == 0 then
        notify('Você não está em um veículo.', 'error')
        return
    end

    SetVehicleFixed(veh)
    SetVehicleEngineHealth(veh, 1000.0)
    SetVehicleBodyHealth(veh, 1000.0)
    SetVehiclePetrolTankHealth(veh, 1000.0)
    notify('Veículo reparado.', 'success')
end)

RegisterNetEvent('domani_admin:client:applyGod', function()
    local ped = cache.ped or PlayerPedId()
    SetEntityHealth(ped, GetEntityMaxHealth(ped))
    SetPedArmour(ped, 100)
end)

RegisterNetEvent('domani_admin:client:kill', function()
    SetEntityHealth(cache.ped or PlayerPedId(), 0)
end)
