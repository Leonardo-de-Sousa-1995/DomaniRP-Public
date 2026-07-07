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
---@return table|nil
function Bridge.getPlayer(source)
    source = tonumber(source)
    if not source then return nil end

    if framework == 'qbox' then
        return exports.qbx_core:GetPlayer(source)
    end

    if framework == 'qbcore' then
        local ok, core = pcall(function()
            return exports['qb-core']:GetCoreObject()
        end)
        if ok and core then return core.Functions.GetPlayer(source) end
    end

    return nil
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
            title = 'Set Sexo',
            description = message,
            type = ntype == 'error' and 'error' or ntype == 'success' and 'success' or 'inform',
        })
        return
    end

    if framework == 'qbox' then
        exports.qbx_core:Notify(source, message, ntype)
        return
    end

    TriggerClientEvent('chat:addMessage', source, {
        args = { 'Set Sexo', message },
    })
end

---@param sex 'm'|'f'
---@return string model
---@return string genderKey
function Bridge.resolveSex(sex)
    sex = sex and tostring(sex):lower() or ''
    if sex == 'f' or sex == 'female' or sex == 'feminino' then
        return Config.Models.female, 'f'
    end
    if sex == 'm' or sex == 'male' or sex == 'masculino' then
        return Config.Models.male, 'm'
    end
    return nil, nil
end

---@param target number
---@param sex 'm'|'f'
---@return boolean
function Bridge.savePlayerSex(target, sex)
    local player = Bridge.getPlayer(target)
    if not player then return false end

    local genderValue = sex == 'f' and 1 or 0

    if framework == 'qbox' then
        player.PlayerData.charinfo.gender = genderValue
        exports.qbx_core:SetCharInfo(target, 'gender', genderValue)
        return true
    end

    if framework == 'qbcore' then
        player.PlayerData.charinfo.gender = genderValue
        player.Functions.SetPlayerData('charinfo', player.PlayerData.charinfo)
        return true
    end

    return false
end

---@param target number
---@param appearance table
---@return boolean
function Bridge.saveAppearance(target, appearance)
    local player = Bridge.getPlayer(target)
    if not player or type(appearance) ~= 'table' then return false end

    local citizenID = player.PlayerData.citizenid
    if not citizenID then return false end

    local model = appearance.model
    if not model then return false end

    local encoded = json.encode(appearance)

    if GetResourceState('illenium-appearance') == 'started' then
        MySQL.update.await('UPDATE playerskins SET active = ? WHERE citizenid = ?', { 0, citizenID })
        MySQL.query.await('DELETE FROM playerskins WHERE citizenid = ? AND model = ?', { citizenID, model })
        MySQL.insert.await(
            'INSERT INTO playerskins (citizenid, model, skin, active) VALUES (?, ?, ?, ?)',
            { citizenID, model, encoded, 1 }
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
    local msg = ('[domani_setgender] %s | admin=%s (%s) | alvo=%s (%s) | %s'):format(
        action,
        admin,
        adminName,
        target,
        targetName,
        detail or ''
    )
    print(msg)

    if Config.Webhook and Config.Webhook ~= '' then
        local payload = json.encode({
            username = 'Domani SetGender',
            content = msg,
        })
        PerformHttpRequest(Config.Webhook, function() end, 'POST', payload, {
            ['Content-Type'] = 'application/json',
        })
    end

    if GetResourceState('domani_admin') == 'started' then
        pcall(function()
            exports.domani_admin:LogAction('setgender', action, admin, target, detail)
        end)
    end
end

--- Sessões autorizadas (evita client salvar/aplicar sem comando admin).
local pendingSessions = {}

---@param target number
---@param admin number
---@param sex 'm'|'f'
function Bridge.beginSession(target, admin, sex)
    pendingSessions[target] = {
        admin = admin,
        sex = sex,
        expires = os.time() + 120,
    }
end

---@param target number
---@return table|nil
function Bridge.getSession(target)
    local session = pendingSessions[target]
    if not session then return nil end
    if session.expires < os.time() then
        pendingSessions[target] = nil
        return nil
    end
    return session
end

---@param target number
function Bridge.clearSession(target)
    pendingSessions[target] = nil
end

AddEventHandler('playerDropped', function()
    pendingSessions[source] = nil
end)
