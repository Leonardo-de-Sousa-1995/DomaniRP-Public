local MenuConfig = DomaniGroupsMenuConfig or {}

local function notify(title, description, ntype)
    lib.notify({ title = title, description = description, type = ntype or 'inform' })
end

RegisterNetEvent('domani_admin:client:openAddJobMenu', function()
    local menuTitle = MenuConfig.menuTitle or 'DEFINIR EMPREGO / GANGUE'

    if not lib.callback.await('domani_admin:server:hasAddJobPerm', false) then
        notify(menuTitle, 'Sem permissao para usar este comando.', 'error')
        return
    end

    local step1 = lib.inputDialog(menuTitle, {
        {
            type = 'number',
            label = 'ID do player',
            icon = 'hashtag',
            required = true,
            min = 1,
        },
        {
            type = 'select',
            label = 'Tipo',
            icon = 'briefcase',
            required = true,
            options = MenuConfig.kindOptions or {
                { value = 'job', label = 'Emprego (Job)' },
                { value = 'gang', label = 'Gangue (Gang)' },
            },
        },
    })

    if not step1 then return end

    local targetId = math.floor(tonumber(step1[1]) or 0)
    local kind = step1[2]

    if targetId <= 0 then
        notify(menuTitle, 'ID invalido.', 'error')
        return
    end

    local orgMenu = lib.callback.await('domani_admin:server:getGroupOrgOptions', false, kind)
    if not orgMenu or not orgMenu.options or #orgMenu.options == 0 then
        notify(menuTitle, 'Nenhuma organizacao disponivel.', 'error')
        return
    end

    local step2 = lib.inputDialog(MenuConfig.stepOrgTitle or 'Selecionar organizacao', {
        {
            type = 'select',
            label = kind == 'job' and 'Emprego' or 'Gangue',
            icon = 'building',
            required = true,
            options = orgMenu.options,
        },
    })

    if not step2 then return end

    local orgName = step2[1]
    if not orgName or orgName == '' then
        notify(menuTitle, 'Organizacao invalida.', 'error')
        return
    end

    local gradeMenu = lib.callback.await('domani_admin:server:getGroupGradeOptions', false, {
        kind = kind,
        orgName = orgName,
    })

    if not gradeMenu or not gradeMenu.options or #gradeMenu.options == 0 then
        notify(menuTitle, 'Nenhum cargo disponivel para esta organizacao.', 'error')
        return
    end

    local step3 = lib.inputDialog(gradeMenu.title, {
        {
            type = 'select',
            label = 'Cargo',
            icon = 'id-badge',
            required = true,
            options = gradeMenu.options,
        },
    })

    if not step3 then return end

    local grade = tonumber(step3[1])
    if grade == nil then
        notify(menuTitle, 'Cargo invalido.', 'error')
        return
    end

    local ok, err = lib.callback.await('domani_admin:server:assignGroup', false, {
        targetId = targetId,
        kind = kind,
        orgName = orgName,
        grade = grade,
    })

    if not ok then
        notify(menuTitle, err or 'Falha ao definir emprego ou gangue.', 'error')
    end
end)
