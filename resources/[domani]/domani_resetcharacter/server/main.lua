---@param source number
---@param args table
---@param reason? string
local function handleResetCharacter(source, args, reason)
    if source ~= 0 and not Bridge.requireStaffPermission(source) then
        return
    end

    local targetId = tonumber(args.id or args[1])
    if not targetId then
        if source ~= 0 then
            Bridge.notify(source, 'Uso: /resetchar [id]', 'error')
        end
        return
    end

    if source ~= 0 and not Bridge.canActOnTarget(source, targetId) then
        return
    end

    local player = exports.qbx_core:GetPlayer(targetId)
    if not player then
        if source ~= 0 then
            Bridge.notify(source, Config.Notify.playerOffline, 'error')
        end
        return
    end

    Bridge.setCreatorAllowed(targetId, true, source, reason)

    if not Bridge.openCreator(targetId) then
        Bridge.clearCreatorAllowed(targetId)
        if source ~= 0 then
            Bridge.notify(source, Config.Notify.adminError, 'error')
        end
        return
    end

    Bridge.notify(targetId, Config.Notify.targetOpened, 'inform')

    if source ~= 0 then
        Bridge.notify(source, Config.Notify.adminSuccess, 'success')
    end

    Bridge.logAction(source, targetId, 'resetchar', reason or 'creator liberado')
end

local function registerResetCommand(name, help)
    lib.addCommand(name, {
        help = help,
        params = {
            { name = 'id', type = 'playerId', help = 'ID do jogador' },
        },
    }, function(source, args)
        handleResetCharacter(source, args)
    end)
end

registerResetCommand('resetchar', 'Liberar refação completa do personagem (creator)')
registerResetCommand('resetaparencia', 'Liberar refação completa da aparência (creator)')
registerResetCommand('liberarcreator', 'Liberar creator completo para o jogador')

lib.callback.register('domani_resetcharacter:server:verifyCreator', function(source)
    return Bridge.isCreatorAllowed(source)
end)

RegisterNetEvent('domani_resetcharacter:server:saveAppearance', function(appearance)
    local src = source
    if not Bridge.isCreatorAllowed(src) then
        Bridge.notify(src, Config.Notify.creatorNotAllowed, 'error')
        return
    end

    if type(appearance) ~= 'table' then return end

    if appearance.model == 'mp_f_freemode_01' then
        exports.qbx_core:SetCharInfo(src, 'gender', 1)
    elseif appearance.model == 'mp_m_freemode_01' then
        exports.qbx_core:SetCharInfo(src, 'gender', 0)
    end

    if not Bridge.saveAppearance(src, appearance) then
        Bridge.notify(src, 'Falha ao salvar aparência.', 'error')
        return
    end

    Bridge.clearCreatorAllowed(src)
    Bridge.notify(src, Config.Notify.targetSaved, 'success')
    TriggerClientEvent('domani_resetcharacter:client:applySaved', src, appearance)
    Bridge.logAction(0, src, 'creator_saved', appearance.model or 'unknown')
end)

RegisterNetEvent('domani_resetcharacter:server:creatorCancelled', function()
    local src = source
    if not Bridge.isCreatorAllowed(src) then return end

    Bridge.clearCreatorAllowed(src)
    Bridge.notify(src, Config.Notify.targetCancelled, 'inform')
end)

--- Tentativa não autorizada: apenas log (sem kick/ban automático).
RegisterNetEvent('domani_resetcharacter:server:requestCreator', function()
    local src = source
    print(('[domani_resetcharacter] Tentativa não autorizada de abrir creator | src=%s'):format(src))
    Bridge.notify(src, Config.Notify.creatorNotAllowed, 'error')
end)
