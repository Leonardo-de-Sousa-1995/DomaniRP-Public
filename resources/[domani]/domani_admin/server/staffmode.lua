local Permissions = require 'server.permissions'
local Logs = require 'server.logs'

local function syncStaffState(source)
    source = tonumber(source)
    if not source then return end

    local isStaff = Permissions.IsStaffMember(source)
    Player(source).state:set('domani_is_staff', isStaff, true)
end

---@param source number
local function resetStaffMode(source)
    source = tonumber(source)
    if not source then return end

    local player = exports.qbx_core:GetPlayer(source)
    if not player or not Permissions.IsStaffMember(source) then return end
    if not player.PlayerData.metadata.optin then return end

    player.PlayerData.metadata.optin = false
    player.Functions.SetMetaData('optin', false)
    TriggerEvent('domani_admin:staffModeChanged', source, false)
end

--- Sempre entra com modo staff inativo (mesmo se ficou salvo no banco)
AddEventHandler('QBCore:Server:PlayerLoaded', function(player)
    if not player or player.Offline then return end

    local src = player.PlayerData.source
    syncStaffState(src)
    if not Permissions.IsStaffMember(src) then return end
    if not player.PlayerData.metadata.optin then return end

    player.PlayerData.metadata.optin = false
    player.Functions.SetMetaData('optin', false)
    TriggerClientEvent('qbx_core:client:setStaffMode', src, false)
    TriggerClientEvent('domani_admin:client:staffModeOff', src)
end)

AddEventHandler('playerJoining', function()
    syncStaffState(source)
end)

CreateThread(function()
    Wait(3000)
    for _, playerId in ipairs(GetPlayers()) do
        syncStaffState(tonumber(playerId))
    end
end)

AddEventHandler('QBCore:Server:OnPlayerUnload', function(source)
    resetStaffMode(source)
end)

AddEventHandler('domani_admin:staffModeChanged', function(source, active)
    source = tonumber(source)
    if not source then return end

    local _, _, label = Permissions.GetStaffRankLevel(source)
    Logs.Action('modostaff', 'Modo staff', source, nil, active and 'Entrou no modo staff' or 'Saiu do modo staff', {
        ['Cargo'] = label,
        ['Status'] = active and 'Ativo' or 'Inativo',
    })

    if not active then
        TriggerClientEvent('domani_admin:client:staffModeOff', source)
    end
end)
