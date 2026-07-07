local CitizenIdConfig = require 'config.citizenid'

local function notify(description, ntype)
    lib.notify({
        title = CitizenIdConfig.menuTitle,
        description = description,
        type = ntype or 'inform',
        duration = 8000,
    })
end

RegisterNetEvent('domani_admin:client:openTrocarIdMenu', function()
    local input = lib.inputDialog(CitizenIdConfig.menuTitle, {
        {
            type = 'input',
            label = 'CitizenID atual',
            description = 'CitizenID do personagem ou ID online do jogador',
            icon = 'hashtag',
            required = true,
        },
        {
            type = 'input',
            label = 'Novo CitizenID',
            description = 'Deve ser numerico e nao pode estar em uso',
            icon = 'arrow-right',
            required = true,
        },
        {
            type = 'textarea',
            label = 'Motivo obrigatorio',
            icon = 'comment',
            required = true,
            min = CitizenIdConfig.minObservationLength,
            autosize = true,
        },
    })

    if not input then return end

    local oldId = tostring(input[1] or ''):gsub('^%s+', ''):gsub('%s+$', '')
    local newId = tostring(input[2] or ''):gsub('^%s+', ''):gsub('%s+$', '')
    local motive = tostring(input[3] or '')

    if oldId == '' or newId == '' then
        notify('Preencha o CitizenID atual e o novo.', 'error')
        return
    end

    local ok, result = lib.callback.await('domani_admin:server:changeCitizenId', false, {
        oldId = oldId,
        newId = newId,
        motive = motive,
    })

    if ok then
        notify(result or 'CitizenID alterado com sucesso.', 'success')
    else
        notify(result or 'Falha ao trocar CitizenID.', 'error')
    end
end)
