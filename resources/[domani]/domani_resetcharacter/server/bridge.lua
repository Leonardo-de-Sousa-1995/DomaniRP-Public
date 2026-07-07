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

---@type table<number, { admin: number, expires: number, reason?: string }>
local creatorAllowed = {}

---@param source number
---@return boolean
function Bridge.requireStaffPermission(source)
    source = tonumber(source)
    if not source or source == 0 then return true end

    local minRank = Config.MinStaffRank or 'master'

    if GetResourceState('domani_admin') == 'started' then
        return exports.domani_admin:RequireStaff(source, minRank, {
            requireOptin = Config.RequireStaffMode ~= false,
        })
    end

    Bridge.notify(source, Config.Notify.noPermission, 'error')
    return false
end

---@param source number
---@param target number
---@return boolean
function Bridge.canActOnTarget(source, target)
    source = tonumber(source)
    target = tonumber(target)
    if not source or not target or source == target then return true end

    if GetResourceState('domani_admin') == 'started' then
        local ok, allowed = pcall(function()
            return exports.domani_admin:CanActOnStaff(source, target)
        end)
        if ok and allowed then return true end
        Bridge.notify(source, 'Você não pode agir sobre um staff de cargo igual ou superior.', 'error')
        return false
    end

    return true
end

---@param source number
---@return boolean
---@deprecated Use Bridge.requireStaffPermission
function Bridge.hasAdminPermission(source)
    return Bridge.requireStaffPermission(source)
end

---@param source number
---@param message string
---@param ntype? string
function Bridge.notify(source, message, ntype)
    source = tonumber(source)
    if not source or not message then return end
    ntype = ntype or 'inform'

    if GetResourceState('ox_lib') == 'started' then
        TriggerClientEvent('ox_lib:notify', source, {
            title = 'Reset Personagem',
            description = message,
            type = ntype == 'error' and 'error' or ntype == 'success' and 'success' or 'inform',
        })
        return
    end

    if framework == 'qbox' then
        exports.qbx_core:Notify(source, message, ntype)
    end
end

---@param target number
---@param allowed boolean
---@param admin? number
---@param reason? string
function Bridge.setCreatorAllowed(target, allowed, admin, reason)
    target = tonumber(target)
    if not target then return end

    if allowed then
        creatorAllowed[target] = {
            admin = admin or 0,
            expires = os.time() + (Config.CreatorFlagDuration or 600),
            reason = reason,
        }
        Player(target).state:set('domaniCreatorAllowed', true, true)
    else
        Bridge.clearCreatorAllowed(target)
    end
end

---@param target number
---@return boolean
function Bridge.isCreatorAllowed(target)
    target = tonumber(target)
    if not target then return false end

    local data = creatorAllowed[target]
    if not data then return false end

    if data.expires < os.time() then
        Bridge.clearCreatorAllowed(target)
        return false
    end

    return true
end

---@param target number
function Bridge.clearCreatorAllowed(target)
    target = tonumber(target)
    if not target then return end
    creatorAllowed[target] = nil
    Player(target).state:set('domaniCreatorAllowed', false, true)
end

---@param target number
function Bridge.openCreator(target)
    target = tonumber(target)
    if not target or not Bridge.isCreatorAllowed(target) then return false end

    if Config.CustomCreatorClientEvent and Config.CustomCreatorClientEvent ~= '' then
        TriggerClientEvent(Config.CustomCreatorClientEvent, target)
        return true
    end

    TriggerClientEvent('domani_resetcharacter:client:openCreator', target)
    return true
end

---@param target number
---@param appearance table
---@return boolean
function Bridge.saveAppearance(target, appearance)
    local player = exports.qbx_core:GetPlayer(target)
    if not player or type(appearance) ~= 'table' then return false end

    local citizenID = player.PlayerData.citizenid
    if not citizenID or not appearance.model then return false end

    if GetResourceState('illenium-appearance') == 'started' then
        local encoded = json.encode(appearance)
        MySQL.update.await('UPDATE playerskins SET active = ? WHERE citizenid = ?', { 0, citizenID })
        MySQL.query.await('DELETE FROM playerskins WHERE citizenid = ? AND model = ?', { citizenID, appearance.model })
        MySQL.insert.await(
            'INSERT INTO playerskins (citizenid, model, skin, active) VALUES (?, ?, ?, ?)',
            { citizenID, appearance.model, encoded, 1 }
        )
        return true
    end

    return false
end

---@param admin number
---@param target number
---@param action string
---@param detail? string
function Bridge.logAction(admin, target, action, detail)
    local adminName = GetPlayerName(admin) or ('ID %s'):format(admin)
    local targetName = GetPlayerName(target) or ('ID %s'):format(target)
    local msg = ('[domani_resetcharacter] %s | admin=%s (%s) | alvo=%s (%s) | %s'):format(
        action,
        admin,
        adminName,
        target,
        targetName,
        detail or ''
    )
    print(msg)

    if Config.Webhook and Config.Webhook ~= '' then
        PerformHttpRequest(Config.Webhook, function() end, 'POST', json.encode({
            username = 'Domani ResetCharacter',
            content = msg,
        }), { ['Content-Type'] = 'application/json' })
    end

    if GetResourceState('domani_admin') == 'started' then
        pcall(function()
            exports.domani_admin:LogAction('resetcharacter', action, admin, target, detail)
        end)
    end
end

CreateThread(function()
    while true do
        Wait(30000)
        local now = os.time()
        for target, data in pairs(creatorAllowed) do
            if data.expires < now then
                Bridge.clearCreatorAllowed(target)
                Bridge.notify(target, Config.Notify.creatorExpired, 'error')
            end
        end
    end
end)

AddEventHandler('playerDropped', function()
    Bridge.clearCreatorAllowed(source)
end)
