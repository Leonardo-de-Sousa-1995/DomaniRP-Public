local activePanelId = nil

local function hidePanel()
    if not activePanelId then return end
    SendNUIMessage({ action = 'close' })
    activePanelId = nil
end

RegisterNetEvent('domani_admin:client:showInfoPanel', function(data)
    if type(data) ~= 'table' or type(data.entries) ~= 'table' then return end

    local panelId = ('domani_admin_%s_%s'):format(data.panelId or 'panel', GetGameTimer())
    activePanelId = panelId

    SendNUIMessage({
        action = 'open',
        title = data.title or 'Informacoes',
        panelType = data.panelType or 'default',
        entries = data.entries,
        autoCloseMs = tonumber(data.autoCloseMs) or 10000,
    })

    local autoCloseMs = tonumber(data.autoCloseMs) or 10000
    SetTimeout(autoCloseMs, function()
        if activePanelId == panelId then
            hidePanel()
        end
    end)
end)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    hidePanel()
end)
