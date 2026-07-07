---@param sex 'm'|'f'
---@return table|nil appearance
local function applyGenderOnClient(target, sex)
    return lib.callback.await('domani_setgender:client:applyDefault', target, sex)
end

---@param source number
---@param args table
---@param forcedSex? 'm'|'f'
local function handleSetSex(source, args, forcedSex)
    if source ~= 0 and not Bridge.requireStaffPermission(source) then
        return
    end

    local targetId = tonumber(args.id or args[1])
    if not targetId then
        if source ~= 0 then
            Bridge.notify(source, 'Uso: /setsexo [id] [m/f]', 'error')
        end
        return
    end

    if source ~= 0 and not Bridge.canActOnTarget(source, targetId) then
        return
    end

    local player = Bridge.getPlayer(targetId)
    if not player then
        if source ~= 0 then
            Bridge.notify(source, Config.Notify.playerOffline, 'error')
        end
        return
    end

    local sexInput = forcedSex or args.sex
    local model, sex = Bridge.resolveSex(sexInput)

    if not model or not sex then
        if source ~= 0 then
            Bridge.notify(source, Config.Notify.invalidSex, 'error')
        end
        return
    end

    Bridge.beginSession(targetId, source, sex)

    if GetResourceState('SecureServe') == 'started' then
        TriggerEvent('SecureServe:Server:AllowPedModelChange', targetId, 15)
    end

    -- Pequena janela para garantir que a sessão exista antes do callback client.
    Wait(0)

    if not Bridge.savePlayerSex(targetId, sex) then
        Bridge.clearSession(targetId)
        if source ~= 0 then
            Bridge.notify(source, Config.Notify.adminError, 'error')
        end
        return
    end

    local appearance = applyGenderOnClient(targetId, sex)
    if not appearance then
        Bridge.clearSession(targetId)
        if source ~= 0 then
            Bridge.notify(source, Config.Notify.adminError, 'error')
        end
        return
    end

    appearance.model = model

    if not Bridge.saveAppearance(targetId, appearance) then
        Bridge.clearSession(targetId)
        if source ~= 0 then
            Bridge.notify(source, Config.Notify.adminError, 'error')
        end
        return
    end

    Bridge.clearSession(targetId)

    Bridge.notify(
        targetId,
        sex == 'f' and Config.Notify.targetFemale or Config.Notify.targetMale,
        'success'
    )

    if source ~= 0 then
        Bridge.notify(source, Config.Notify.adminSuccess, 'success')
    end

    Bridge.logAction(source, targetId, 'setsexo', ('sexo=%s model=%s'):format(sex, model))
end

lib.addCommand('setsexo', {
    help = 'Alterar sexo/modelo de um jogador (sem creator)',
    params = {
        { name = 'id', type = 'playerId', help = 'ID do jogador' },
        { name = 'sex', type = 'string', help = 'm ou f' },
    },
}, function(source, args)
    handleSetSex(source, args)
end)

lib.addCommand('setfeminino', {
    help = 'Definir jogador como feminino (mp_f_freemode_01)',
    params = {
        { name = 'id', type = 'playerId', help = 'ID do jogador' },
    },
}, function(source, args)
    handleSetSex(source, args, 'f')
end)

lib.addCommand('setmasculino', {
    help = 'Definir jogador como masculino (mp_m_freemode_01)',
    params = {
        { name = 'id', type = 'playerId', help = 'ID do jogador' },
    },
}, function(source, args)
    handleSetSex(source, args, 'm')
end)

--- Callback client só é invocado pelo servidor após comando admin (não exige revalidação).
lib.callback.register('domani_setgender:server:canApply', function(source)
    return Bridge.getSession(source) ~= nil
end)
