local TuningConfig = require 'config.tuning'

local function notify(description, ntype)
    lib.notify({ title = 'Domani Admin', description = description, type = ntype or 'inform' })
end

local function applyMaxTune(vehicle)
    SetVehicleModKit(vehicle, 0)

    for modType = 0, 49 do
        local modCount = GetNumVehicleMods(vehicle, modType)
        if modCount and modCount > 0 then
            local index = modType == 14 and math.min(16, modCount - 1) or modCount - 1
            if index >= 0 then
                SetVehicleMod(vehicle, modType, index, modType == 23 or modType == 24)
            end
        end
    end

    ToggleVehicleMod(vehicle, 17, true)
    ToggleVehicleMod(vehicle, 18, true)
    ToggleVehicleMod(vehicle, 19, true)
    ToggleVehicleMod(vehicle, 20, true)
    ToggleVehicleMod(vehicle, 21, true)
    ToggleVehicleMod(vehicle, 22, true)

    SetVehicleWindowTint(vehicle, TuningConfig.windowTint or 1)

    if TuningConfig.bulletproofTyres ~= false then
        SetVehicleTyresCanBurst(vehicle, false)
    end

    local plate = tostring(TuningConfig.plateText or 'Staff'):sub(1, 8)
    SetVehicleNumberPlateText(vehicle, plate)
    SetVehicleNumberPlateTextIndex(vehicle, TuningConfig.plateIndex or 5)

    SetVehicleFixed(vehicle)
    SetVehicleEngineHealth(vehicle, 1000.0)
    SetVehicleBodyHealth(vehicle, 1000.0)
    SetVehiclePetrolTankHealth(vehicle, 1000.0)
    SetVehicleDirtLevel(vehicle, 0.0)
end

RegisterNetEvent('domani_admin:client:applyMaxTune', function()
    local ped = cache.ped
    local vehicle = GetVehiclePedIsIn(ped, false)
    if vehicle == 0 then
        notify('Entre em um veículo para usar o tuning.', 'error')
        return
    end

    if GetPedInVehicleSeat(vehicle, -1) ~= ped then
        notify('Você precisa estar no banco do motorista.', 'error')
        return
    end

    applyMaxTune(vehicle)

    local model = GetEntityModel(vehicle)
    local displayName = GetDisplayNameFromVehicleModel(model)
    if displayName == 'CARNOTFOUND' then displayName = tostring(model) end

    TriggerServerEvent('domani_admin:server:tuningApplied', {
        model = displayName,
        plate = GetVehicleNumberPlateText(vehicle),
    })

    notify('Tuning máximo aplicado.', 'success')
end)
