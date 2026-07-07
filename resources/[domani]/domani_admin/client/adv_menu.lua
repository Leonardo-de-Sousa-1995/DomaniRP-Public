local AdvConfig = DomaniAdvConfig

local function notify(description, ntype)
    lib.notify({ title = AdvConfig.menuTitle, description = description, type = ntype or 'inform' })
end

RegisterNetEvent('domani_admin:client:openUnadvMenu', function()
    local input = lib.inputDialog('REMOVER ADV DOMANI', {
        {
            type = 'number',
            label = 'ID do player',
            icon = 'hashtag',
            required = true,
            min = 1,
        },
        {
            type = 'textarea',
            label = 'Motivo da remocao',
            icon = 'comment',
            required = true,
            min = 3,
            autosize = true,
        },
    })

    if not input then return end

    local targetId = math.floor(tonumber(input[1]) or 0)
    local motive = tostring(input[2] or '')

    if targetId <= 0 then
        notify('ID invalido.', 'error')
        return
    end

    local ok, err = lib.callback.await('domani_admin:server:removeAdv', false, {
        targetId = targetId,
        motive = motive,
    })

    if not ok then
        notify(err or 'Falha ao remover ADV.', 'error')
    end
end)

RegisterNetEvent('domani_admin:client:openAdvMenu', function()
    local menu = lib.callback.await('domani_admin:server:getAdvMenu', false)
    if not menu then
        notify('Sem permissao para aplicar ADV.', 'error')
        return
    end

    local input = lib.inputDialog(menu.title, {
        {
            type = 'number',
            label = 'ID do player',
            icon = 'hashtag',
            required = true,
            min = 1,
        },
        {
            type = 'select',
            label = 'Tipo de advertencia',
            icon = 'gavel',
            required = true,
            options = menu.options,
        },
        {
            type = 'textarea',
            label = 'Observacao obrigatoria',
            icon = 'comment',
            required = true,
            min = AdvConfig.minObservationLength,
            autosize = true,
        },
    })

    if not input then return end

    local targetId = math.floor(tonumber(input[1]) or 0)
    local advKey = input[2]
    local observation = tostring(input[3] or '')

    if targetId <= 0 then
        notify('ID invalido.', 'error')
        return
    end

    local ok, err = lib.callback.await('domani_admin:server:applyAdv', false, {
        targetId = targetId,
        advKey = advKey,
        observation = observation,
    })

    if not ok then
        notify(err or 'Falha ao aplicar ADV.', 'error')
    end
end)

RegisterCommand('domani_adv_menu', function()
    TriggerEvent('domani_admin:client:openAdvMenu')
end, false)
