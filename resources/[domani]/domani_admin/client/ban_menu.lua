local BanConfig = DomaniBanConfig

local function notify(title, description, ntype)
    lib.notify({ title = title, description = description, type = ntype or 'inform' })
end

RegisterNetEvent('domani_admin:client:openBanMenu', function()
    local menu = lib.callback.await('domani_admin:server:getBanMenu', false)
    if not menu then
        notify(BanConfig.menuTitle, 'Sem permissao para aplicar ban.', 'error')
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
            label = 'Tipo de banimento',
            icon = 'ban',
            required = true,
            options = menu.options,
        },
        {
            type = 'textarea',
            label = 'Observacao obrigatoria',
            icon = 'comment',
            required = true,
            min = BanConfig.minObservationLength,
            autosize = true,
        },
    })

    if not input then return end

    local targetId = math.floor(tonumber(input[1]) or 0)
    local banKey = input[2]
    local observation = tostring(input[3] or '')

    if targetId <= 0 then
        notify(BanConfig.menuTitle, 'ID invalido.', 'error')
        return
    end

    local ok, err = lib.callback.await('domani_admin:server:applyBan', false, {
        targetId = targetId,
        banKey = banKey,
        observation = observation,
    })

    if not ok then
        notify(BanConfig.menuTitle, err or 'Falha ao aplicar ban.', 'error')
    end
end)

RegisterNetEvent('domani_admin:client:openUnbanMenu', function()
    local input = lib.inputDialog(BanConfig.unbanMenuTitle, {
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
        notify(BanConfig.unbanMenuTitle, 'ID invalido.', 'error')
        return
    end

    local ok, err = lib.callback.await('domani_admin:server:removeBan', false, {
        targetId = targetId,
        motive = motive,
    })

    if not ok then
        notify(BanConfig.unbanMenuTitle, err or 'Falha ao remover ban.', 'error')
    end
end)
