local BackpackConfig = require 'config.backpack'
local Permissions = require 'server.permissions'

local Backpack = {}

local function getDefaultMaxWeight()
    return GetConvarInt('inventory:weight', 85000)
end

function Backpack.HasStaffBackpack(source)
    source = tonumber(source)
    if not source then return false end

    if IsPlayerAceAllowed(source --[[@as string]], BackpackConfig.acePermission or 'mochilastaff') then
        return true
    end

    local staffLevel = Permissions.GetStaffRankLevel(source)
    return staffLevel >= (BackpackConfig.minStaffLevel or 4)
end

function Backpack.Apply(source, retries)
    source = tonumber(source)
    if not source or GetResourceState('ox_inventory') ~= 'started' then return end

    retries = retries or 0
    local maxWeight = Backpack.HasStaffBackpack(source)
        and (BackpackConfig.maxWeightGrams or 25000000)
        or getDefaultMaxWeight()

    local inventory = exports.ox_inventory:GetInventory(source)
    if not inventory then
        if retries < 15 then
            SetTimeout(500, function()
                Backpack.Apply(source, retries + 1)
            end)
        end
        return
    end

    exports.ox_inventory:SetMaxWeight(source, maxWeight)
end

AddEventHandler('QBCore:Server:PlayerLoaded', function(player)
    if not player or player.Offline then return end
    Backpack.Apply(player.PlayerData.source)
end)

AddStateBagChangeHandler('loadInventory', nil, function(bagName, _, value)
    if not value then return end
    local src = GetPlayerFromStateBagName(bagName)
    if src and src > 0 then
        Backpack.Apply(src)
    end
end)

AddEventHandler('QBCore:Server:OnPermissionUpdate', function(source)
    Backpack.Apply(source)
end)

AddEventHandler('ox_inventory:openedInventory', function(playerId)
    Backpack.Apply(tonumber(playerId))
end)

AddEventHandler('onResourceStart', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then return end

    SetTimeout(2000, function()
        for _, playerId in ipairs(GetPlayers()) do
            Backpack.Apply(tonumber(playerId))
        end
    end)
end)

exports('HasStaffBackpack', Backpack.HasStaffBackpack)
exports('ApplyStaffBackpack', Backpack.Apply)

return Backpack
