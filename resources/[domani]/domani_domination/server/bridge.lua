---@class DomaniDominationBridge
Bridge = Bridge or {}

local framework = Config.Framework

local function detectFramework()
    if framework ~= 'auto' then return framework end
    if GetResourceState('qbx_core') == 'started' then return 'qbox' end
    if GetResourceState('qb-core') == 'started' then return 'qbcore' end
    if GetResourceState('vrp') == 'started' then return 'vrp' end
    return 'standalone'
end

framework = detectFramework()

---@param source number
---@return table|nil
local function getQboxPlayer(source)
    local ok, player = pcall(function()
        return exports.qbx_core:GetPlayer(source)
    end)
    if ok and player then return player end
    return nil
end

---@param source number
---@return table|nil
local function getQbPlayer(source)
    local ok, core = pcall(function()
        return exports['qb-core']:GetCoreObject()
    end)
    if not ok or not core then return nil end
    return core.Functions.GetPlayer(source)
end

--- Retorna nome interno da gangue e label amigável.
---@param source number
---@return string|nil gangName
---@return string|nil gangLabel
function Bridge.getPlayerGang(source)
    source = tonumber(source)
    if not source then return nil end

    if framework == 'qbox' then
        local player = getQboxPlayer(source)
        if not player or not player.PlayerData.gang then return nil end
        local gang = player.PlayerData.gang
        local name = gang.name and tostring(gang.name):lower() or nil
        if not name or name == '' or name == 'none' then return nil end
        return name, gang.label or name
    end

    if framework == 'qbcore' then
        local player = getQbPlayer(source)
        if not player or not player.PlayerData.gang then return nil end
        local gang = player.PlayerData.gang
        local name = gang.name and tostring(gang.name):lower() or nil
        if not name or name == '' or name == 'none' then return nil end
        return name, gang.label or name
    end

    if framework == 'vrp' then
        -- Adapte conforme seu VRP (exemplo genérico via state bag).
        local gangName = Player(source).state.gang
        if not gangName or gangName == '' then return nil end
        gangName = tostring(gangName):lower()
        return gangName, gangName
    end

    return nil
end

---@param source number
---@return boolean
function Bridge.isPlayerDead(source)
    source = tonumber(source)
    if not source then return true end

    if framework == 'qbox' then
        local player = getQboxPlayer(source)
        if not player then return true end
        local meta = player.PlayerData.metadata or {}
        if meta.isdead or meta.inlaststand then return true end
        local state = Player(source).state
        if state and (state.isDead or state.dead) then return true end
        return false
    end

    if framework == 'qbcore' then
        local player = getQbPlayer(source)
        if not player then return true end
        local meta = player.PlayerData.metadata or {}
        return meta.isdead == true or meta.inlaststand == true
    end

    if framework == 'vrp' then
        return Player(source).state.isDead == true
    end

    return IsEntityDead(GetPlayerPed(source))
end

---@param source number
---@param amount number
---@return boolean
function Bridge.giveDirtyMoney(source, amount)
    source = tonumber(source)
    amount = math.floor(tonumber(amount) or 0)
    if not source or amount <= 0 then return false end

    if GetResourceState('ox_inventory') == 'started' then
        local ok = exports.ox_inventory:AddItem(source, Config.DirtyMoneyItem, amount)
        return ok == true or ok ~= false
    end

    if framework == 'qbox' then
        local player = getQboxPlayer(source)
        if not player then return false end
        player.Functions.AddItem(Config.DirtyMoneyItem, amount)
        return true
    end

    if framework == 'qbcore' then
        local player = getQbPlayer(source)
        if not player then return false end
        player.Functions.AddItem(Config.DirtyMoneyItem, amount)
        return true
    end

    return false
end

--- Notifica um jogador (wrapper — adapte notify/chat aqui).
---@param source number
---@param message string
---@param ntype? string
function Bridge.notify(source, message, ntype)
    source = tonumber(source)
    if not source or not message then return end
    ntype = ntype or 'inform'

    if GetResourceState('ox_lib') == 'started' then
        TriggerClientEvent('ox_lib:notify', source, {
            title = 'Dominação',
            description = message,
            type = ntype == 'error' and 'error' or ntype == 'success' and 'success' or 'inform',
            duration = 8000,
        })
        return
    end

    if framework == 'qbox' then
        exports.qbx_core:Notify(source, message, ntype)
        return
    end

    if framework == 'qbcore' then
        TriggerClientEvent('QBCore:Notify', source, message, ntype)
        return
    end

    TriggerClientEvent('chat:addMessage', source, {
        color = { 160, 32, 240 },
        multiline = true,
        args = { 'Dominação', message },
    })
end

--- Notifica todos os membros de gangues online.
---@param message string
function Bridge.notifyGangs(message)
    if not message then return end

    for _, playerId in ipairs(GetPlayers()) do
        local src = tonumber(playerId)
        local gangName = Bridge.getPlayerGang(src)
        if gangName then
            Bridge.notify(src, message, 'inform')
        end
    end
end

---@param source number
---@return boolean
function Bridge.isAdmin(source)
    source = tonumber(source)
    if not source then return false end
    if IsPlayerAceAllowed(source, Config.AdminAce) then return true end
    if IsPlayerAceAllowed(source, 'command') then return true end

    if framework == 'qbox' then
        local ok, allowed = pcall(function()
            return exports.qbx_core:HasPermission(source, 'admin')
        end)
        if ok and allowed then return true end
    end

    return false
end

--- Coordenadas server-side do jogador (OneSync).
---@param source number
---@return vector3|nil
function Bridge.getPlayerCoords(source)
    source = tonumber(source)
    if not source then return nil end
    local ped = GetPlayerPed(source)
    if not ped or ped == 0 then return nil end
    return GetEntityCoords(ped)
end

--- Label amigável de uma gangue pelo nome interno.
---@param gangName string
---@return string
function Bridge.getGangLabel(gangName)
    gangName = gangName and tostring(gangName):lower() or ''
    if gangName == '' then return 'Desconhecida' end

    if framework == 'qbox' then
        local ok, gangs = pcall(function()
            return exports.qbx_core:GetGangs()
        end)
        if ok and gangs and gangs[gangName] then
            return gangs[gangName].label or gangName
        end
    end

    -- Fallback: primeira letra maiúscula
    return gangName:sub(1, 1):upper() .. gangName:sub(2)
end

if Config.Debug then
    print(('[domani_domination] Bridge carregado — framework: %s'):format(framework))
end
