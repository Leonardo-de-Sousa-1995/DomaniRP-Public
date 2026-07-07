local Helpers = require 'server.helpers'

local Permissions = {}

local function normalizeRank(rank)
    return tostring(rank or ''):gsub('^group%.', ''):lower()
end

local function getRankLevel(rank)
    rank = normalizeRank(rank)
    local info = DomaniRanks[rank]
    return info and info.level or nil
end

function Permissions.GetStaffRankLevel(source)
    source = tonumber(source)
    if not source then return 0 end

    for i = 1, #DomaniRankOrder do
        local rank = DomaniRankOrder[i]
        if IsPlayerAceAllowed(source --[[@as string]], rank) then
            return DomaniRanks[rank].level, rank, DomaniRanks[rank].label
        end
    end

    -- Compatibilidade: quem ainda tiver ace admin (ex-group.admin) conta como CEO
    if IsPlayerAceAllowed(source --[[@as string]], 'admin') then
        return DomaniRanks.ceo.level, 'ceo', DomaniRanks.ceo.label
    end

    return 0, nil, 'Player'
end

function Permissions.GetStaffRankKey(source)
    local _, rank = Permissions.GetStaffRankLevel(source)
    return rank
end

function Permissions.GetStaffRankLabel(source)
    local _, _, label = Permissions.GetStaffRankLevel(source)
    return label
end

function Permissions.GroupPrincipal(rank)
    return ('group.%s'):format(normalizeRank(rank))
end

function Permissions.HasStaffPerm(source, required)
    source = tonumber(source)
    if not source then return false end

    local requiredLevel = getRankLevel(required)
    if not requiredLevel then
        return IsPlayerAceAllowed(source --[[@as string]], normalizeRank(required))
    end

    local staffLevel = Permissions.GetStaffRankLevel(source)
    return staffLevel >= requiredLevel
end

function Permissions.IsStaffMember(source)
    return Permissions.GetStaffRankLevel(source) > 0
end

function Permissions.IsStaffOptin(source)
    if not Permissions.IsStaffMember(source) then return false end
    local player = exports.qbx_core:GetPlayer(source)
    if not player then return false end
    return player.PlayerData.metadata.optin == true
end

--- Staff so pode agir sobre alvo com cargo estritamente inferior
function Permissions.CanActOnStaff(source, target)
    source = tonumber(source)
    target = tonumber(target)
    if not source or not target then return false end
    if source == target then return true end

    local actorLevel = Permissions.GetStaffRankLevel(source)
    local targetLevel = Permissions.GetStaffRankLevel(target)

    if targetLevel == 0 then return true end
    return actorLevel > targetLevel
end

--- Ninguem pode setar cargo igual ou superior ao proprio
function Permissions.CanAssignStaffRank(source, rank)
    local actorLevel = Permissions.GetStaffRankLevel(source)
    local newLevel = getRankLevel(rank)
    if not newLevel or actorLevel == 0 then return false end
    return newLevel < actorLevel
end

function Permissions.RequireStaff(source, required, opts)
    opts = opts or {}
    source = tonumber(source)
    if not source then return false end

    if not Permissions.HasStaffPerm(source, required) then
        Helpers.notify(source, 'Você não tem permissão para esta ação.', 'error')
        return false
    end

    if opts.requireOptin ~= false then
        local guards = require 'config.guards'
        if guards.requireStaffMode and not Permissions.IsStaffOptin(source) then
            Helpers.notify(source, 'Ative o /modostaff antes de usar comandos administrativos.', 'error')
            return false
        end
    end

    return true
end

function Permissions.RequireStaffOnTarget(source, target)
    if not Permissions.CanActOnStaff(source, target) then
        Helpers.notify(source, 'Você não pode agir sobre um staff de cargo igual ou superior.', 'error')
        return false
    end
    return true
end

function Permissions.RemoveAllStaffRanks(source)
    for i = 1, #DomaniStaffRankKeys do
        local rank = DomaniStaffRankKeys[i]
        if IsPlayerAceAllowed(source --[[@as string]], rank) then
            lib.removePrincipal(('player.%s'):format(source), Permissions.GroupPrincipal(rank))
        end
    end
    TriggerClientEvent('QBCore:Client:OnPermissionUpdate', source)
    TriggerEvent('QBCore:Server:OnPermissionUpdate', source)
end

function Permissions.SetStaffRank(source, rank)
    rank = normalizeRank(rank)
    if not DomaniRanks[rank] then return false end

    Permissions.RemoveAllStaffRanks(source)
    lib.addPrincipal(('player.%s'):format(source), Permissions.GroupPrincipal(rank))
    TriggerClientEvent('QBCore:Client:OnPermissionUpdate', source)
    TriggerEvent('QBCore:Server:OnPermissionUpdate', source)
    return true
end

function Permissions.HasStreamerRole(source)
    source = tonumber(source)
    if not source then return false end
    return IsPlayerAceAllowed(source --[[@as string]], 'streamer')
end

function Permissions.SetStreamerRole(source)
    source = tonumber(source)
    if not source then return false end
    if Permissions.HasStreamerRole(source) then return true end

    lib.addPrincipal(('player.%s'):format(source), Permissions.GroupPrincipal('streamer'))
    TriggerClientEvent('QBCore:Client:OnPermissionUpdate', source)
    TriggerEvent('QBCore:Server:OnPermissionUpdate', source)
    return true
end

function Permissions.RemoveStreamerRole(source)
    source = tonumber(source)
    if not source then return false end
    if not Permissions.HasStreamerRole(source) then return true end

    lib.removePrincipal(('player.%s'):format(source), Permissions.GroupPrincipal('streamer'))
    TriggerClientEvent('QBCore:Client:OnPermissionUpdate', source)
    TriggerEvent('QBCore:Server:OnPermissionUpdate', source)
    return true
end

exports('GetStaffRankLevel', Permissions.GetStaffRankLevel)
exports('GetStaffRankKey', Permissions.GetStaffRankKey)
exports('HasStaffPerm', Permissions.HasStaffPerm)
exports('CanActOnStaff', Permissions.CanActOnStaff)
exports('CanAssignStaffRank', Permissions.CanAssignStaffRank)
exports('GroupPrincipal', Permissions.GroupPrincipal)
exports('IsStaffOptin', Permissions.IsStaffOptin)
exports('RequireStaff', Permissions.RequireStaff)
exports('HasStreamerRole', Permissions.HasStreamerRole)

return Permissions
