local function formatMoney(amount)
    amount = math.floor(tonumber(amount) or 0)
    local negative = amount < 0
    amount = math.abs(amount)
    local formatted = tostring(amount):reverse():gsub('(%d%d%d)', '%1.'):reverse():gsub('^%.', '')
    return negative and ('-%s'):format(formatted) or formatted
end

local function buildJobLabel(job)
    job = job or {}
    local label = job.label or 'Desempregado'
    local grade = job.grade and job.grade.name
    if grade and grade ~= '' and grade ~= label then
        return ('%s — %s'):format(label, grade)
    end
    return label
end

local function pushInventoryPanel()
    if GetResourceState('ox_inventory') ~= 'started' then return end

    local pd = exports.qbx_core:GetPlayerData()
    if not pd or not pd.citizenid then return end

    local charinfo = pd.charinfo or {}
    local money = pd.money or {}

    lib.callback('domani_admin:server:getInventoryPanel', false, function(extra)
        extra = extra or {}

        exports.ox_inventory:displayMetadata({
            { ['Passaporte'] = pd.citizenid or '—' },
            { ['Telefone'] = charinfo.phone or '—' },
            { ['Idade'] = charinfo.birthdate or '—' },
            { ['Profissão'] = buildJobLabel(pd.job) },
            { ['Carteira'] = formatMoney(money.cash) },
            { ['Banco'] = formatMoney(money.bank) },
            { ['Dinheiro Sujo'] = formatMoney(extra.dirty or 0) },
        })
    end)
end

AddStateBagChangeHandler('invOpen', ('player:%s'):format(cache.serverId), function(_, _, value)
    if value then
        SetTimeout(150, pushInventoryPanel)
    end
end)

RegisterNetEvent('QBCore:Client:OnMoneyChange', function()
    if LocalPlayer.state.invOpen then
        pushInventoryPanel()
    end
end)

RegisterNetEvent('QBCore:Player:SetPlayerData', function()
    if LocalPlayer.state.invOpen then
        pushInventoryPanel()
    end
end)

RegisterNetEvent('qbx_core:client:onJobUpdate', function()
    if LocalPlayer.state.invOpen then
        pushInventoryPanel()
    end
end)
