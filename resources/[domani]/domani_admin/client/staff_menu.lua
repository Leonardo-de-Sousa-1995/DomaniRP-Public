local StaffConfig = DomaniStaffMenuConfig or {}

local function notify(title, description, ntype)
    lib.notify({ title = title, description = description, type = ntype or 'inform' })
end

RegisterNetEvent('domani_admin:client:openSetStaffMenu', function()
    local menu = lib.callback.await('domani_admin:server:getSetStaffMenu', false)
    if not menu then
        notify(StaffConfig.setMenuTitle or 'STAFF DOMANI', 'Sem permissao ou nenhum cargo disponivel abaixo do seu.', 'error')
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
            label = 'Cargo staff',
            icon = 'user-shield',
            required = true,
            options = menu.options,
        },
    })

    if not input then return end

    local targetId = math.floor(tonumber(input[1]) or 0)
    local rank = input[2]

    if targetId <= 0 then
        notify(menu.title, 'ID invalido.', 'error')
        return
    end

    local ok, err = lib.callback.await('domani_admin:server:assignStaff', false, {
        targetId = targetId,
        rank = rank,
    })

    if not ok then
        notify(menu.title, err or 'Falha ao definir cargo staff.', 'error')
    end
end)

RegisterNetEvent('domani_admin:client:openRemStaffMenu', function()
    if not lib.callback.await('domani_admin:server:hasRemStaffPerm', false) then
        notify(StaffConfig.remMenuTitle or 'STAFF DOMANI', 'Sem permissao para remover staff.', 'error')
        return
    end

    local input = lib.inputDialog(StaffConfig.remMenuTitle or 'REMOVER STAFF DOMANI', {
        {
            type = 'number',
            label = 'ID do player',
            icon = 'hashtag',
            required = true,
            min = 1,
        },
    })

    if not input then return end

    local targetId = math.floor(tonumber(input[1]) or 0)
    if targetId <= 0 then
        notify(StaffConfig.remMenuTitle or 'REMOVER STAFF DOMANI', 'ID invalido.', 'error')
        return
    end

    local ok, err = lib.callback.await('domani_admin:server:removeStaff', false, {
        targetId = targetId,
    })

    if not ok then
        notify(StaffConfig.remMenuTitle or 'REMOVER STAFF DOMANI', err or 'Falha ao remover cargo staff.', 'error')
    end
end)
