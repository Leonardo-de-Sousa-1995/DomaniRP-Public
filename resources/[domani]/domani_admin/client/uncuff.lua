local function resetCuffAccessory()
    local ped = cache.ped or PlayerPedId()
    SetPedComponentVariation(ped, 7, 0, 0, 2)
end

RegisterNetEvent('domani_admin:client:uncuffVisuals', function()
    resetCuffAccessory()
end)

--- Compatibilidade com evento legado vRPex (disparado no client do jogador algemado)
RegisterNetEvent('admcuff', function()
    TriggerServerEvent('domani_admin:server:uncuffLegacy')
end)
