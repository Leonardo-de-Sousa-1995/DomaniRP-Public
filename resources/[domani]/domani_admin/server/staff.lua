local Helpers = require 'server.helpers'
local Permissions = require 'server.permissions'
local Logs = require 'server.logs'
local PermConfig = require 'config.permissions'

local StaffConfig = DomaniStaffMenuConfig or {}

local Staff = {}

function Staff.GetAssignableRankOptions(source)
    local actorLevel = Permissions.GetStaffRankLevel(source)
    local options = {}

    for i = #DomaniRankOrder, 1, -1 do
        local rank = DomaniRankOrder[i]
        local info = DomaniRanks[rank]
        if info and info.level < actorLevel then
            options[#options + 1] = {
                value = rank,
                label = info.label,
            }
        end
    end

    return options
end

function Staff.Assign(source, targetId, rank)
    source = tonumber(source)
    targetId = math.floor(tonumber(targetId) or 0)
    rank = tostring(rank or ''):lower()

    if not Permissions.RequireStaff(source, PermConfig.commands.setstaff) then
        return false, 'Sem permissao.'
    end

    if targetId <= 0 then return false, 'ID invalido.' end
    if source == targetId then return false, 'Voce nao pode alterar o proprio cargo staff por aqui.' end
    if not DomaniRanks[rank] then return false, 'Cargo invalido.' end
    if not Helpers.isOnline(targetId) then return false, 'Jogador offline.' end

    if not Permissions.CanAssignStaffRank(source, rank) then
        return false, 'Voce so pode definir cargos abaixo do seu.'
    end

    if not Permissions.CanActOnStaff(source, targetId) then
        return false, 'Voce nao pode alterar staff de cargo igual ou superior ao seu.'
    end

    if not Permissions.SetStaffRank(targetId, rank) then
        return false, 'Falha ao definir cargo.'
    end

    Helpers.notify(source, ('Cargo %s definido para %s.'):format(DomaniRanks[rank].label, Helpers.getCharName(targetId)), 'success')
    Helpers.notify(targetId, ('Seu cargo staff foi definido como %s. Use /modostaff.'):format(DomaniRanks[rank].label), 'inform')
    Logs.Action('setstaff', 'Set staff', source, targetId, 'Cargo staff alterado', { ['Novo cargo'] = DomaniRanks[rank].label })
    return true
end

function Staff.Remove(source, targetId)
    source = tonumber(source)
    targetId = math.floor(tonumber(targetId) or 0)

    if not Permissions.RequireStaff(source, PermConfig.commands.remstaff) then
        return false, 'Sem permissao.'
    end

    if targetId <= 0 then return false, 'ID invalido.' end
    if source == targetId then return false, 'Voce nao pode remover o proprio cargo staff por aqui.' end
    if not Helpers.isOnline(targetId) then return false, 'Jogador offline.' end

    if Permissions.GetStaffRankLevel(targetId) == 0 then
        return false, 'Este jogador nao possui cargo staff.'
    end

    if not Permissions.CanActOnStaff(source, targetId) then
        return false, 'Voce nao pode remover staff de cargo igual ou superior ao seu.'
    end

    Permissions.RemoveAllStaffRanks(targetId)
    Helpers.notify(source, ('Cargos staff removidos de %s.'):format(Helpers.getCharName(targetId)), 'success')
    Helpers.notify(targetId, 'Seus cargos staff foram removidos.', 'error')
    Logs.Action('remstaff', 'Remove staff', source, targetId, 'Cargos staff removidos')
    return true
end

lib.callback.register('domani_admin:server:getSetStaffMenu', function(source)
    if not Permissions.RequireStaff(source, PermConfig.commands.setstaff) then return nil end

    local options = Staff.GetAssignableRankOptions(source)
    if #options == 0 then return nil end

    return {
        title = StaffConfig.setMenuTitle or 'ADICIONAR STAFF DOMANI',
        options = options,
    }
end)

lib.callback.register('domani_admin:server:hasRemStaffPerm', function(source)
    return Permissions.RequireStaff(source, PermConfig.commands.remstaff)
end)

lib.callback.register('domani_admin:server:assignStaff', function(source, payload)
    if type(payload) ~= 'table' then return false, 'Payload invalido.' end
    return Staff.Assign(source, payload.targetId, payload.rank)
end)

lib.callback.register('domani_admin:server:removeStaff', function(source, payload)
    if type(payload) ~= 'table' then return false, 'Payload invalido.' end
    return Staff.Remove(source, payload.targetId)
end)

return Staff
