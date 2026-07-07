lib.callback.register('domani_setgender:client:applyDefault', function(sex)
    sex = sex == 'f' and 'f' or 'm'
    local model = sex == 'f' and Config.Models.female or Config.Models.male
    local clothes = sex == 'f' and Config.DefaultClothes.Female or Config.DefaultClothes.Male

    if GetResourceState('illenium-appearance') == 'started' then
        exports['illenium-appearance']:setPlayerModel(model)
        local ped = cache.ped

        exports['illenium-appearance']:setPedTattoos(ped, {})
        ClearPedDecorations(ped)
        exports['illenium-appearance']:setPedComponents(ped, clothes.Components)
        exports['illenium-appearance']:setPedProps(ped, clothes.Props)
        exports['illenium-appearance']:setPedHair(ped, clothes.Hair, {})

        return exports['illenium-appearance']:getPedAppearance(ped)
    end

    -- Fallback mínimo sem illenium
    local modelHash = joaat(model)
    RequestModel(modelHash)
    while not HasModelLoaded(modelHash) do Wait(0) end
    SetPlayerModel(cache.playerId, modelHash)
    SetModelAsNoLongerNeeded(modelHash)
    SetPedDefaultComponentVariation(cache.ped)

    return {
        model = model,
        components = clothes.Components,
        props = clothes.Props,
        hair = clothes.Hair,
        tattoos = {},
    }
end)
