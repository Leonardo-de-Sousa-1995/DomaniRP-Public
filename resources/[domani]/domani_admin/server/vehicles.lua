local Helpers = require 'server.helpers'

local Vehicles = {}

--- Spawna veiculo staff temporario (Senior+ via comando /car).
---@return boolean ok
---@return string? model
---@return string? plate
---@return string? err
function Vehicles.SpawnStaffCar(source, model)
    source = tonumber(source)
    if not source then return false, nil, nil, 'invalid_source' end

    model = tostring(model or ''):lower():gsub('%s+', ''):gsub('[^%w_]', '')
    if model == '' then
        return false, nil, nil, 'missing_model'
    end

    local ped = GetPlayerPed(source)
    if not ped or ped == 0 then
        return false, model, nil, 'invalid_ped'
    end

    local currentVehicle = GetVehiclePedIsIn(ped, false)
    if currentVehicle and currentVehicle ~= 0 then
        DeleteEntity(currentVehicle)
    end

    local netId, vehicle = qbx.spawnVehicle({
        model = model,
        spawnSource = ped,
        warp = true,
        bucket = GetPlayerRoutingBucket(source),
    })

    if not netId or not vehicle or vehicle == 0 then
        return false, model, nil, 'spawn_failed'
    end

    local plate = qbx.getVehiclePlate(vehicle)

    if not Entity(vehicle).state.sessionId then
        pcall(function()
            exports.qbx_core:CreateSessionId(vehicle)
        end)
    end

    if GetResourceState('ox_fuel') == 'started' then
        Entity(vehicle).state:set('fuel', 100.0, true)
    end

    pcall(function()
        exports.qbx_vehiclekeys:GiveKeys(source, vehicle, true)
    end)

    if plate and plate ~= '' then
        TriggerClientEvent('vehiclekeys:client:SetOwner', source, plate)
    end

    if GetResourceState('qbx_vehiclekeys') == 'started' then
        TriggerEvent('qb-vehiclekeys:server:setVehLockState', netId, 1)
    else
        SetVehicleDoorsLocked(vehicle, 1)
    end

    return true, model, plate, nil
end

function Vehicles.NotifySpawnError(source, err, model)
    if err == 'missing_model' then
        Helpers.notify(source, 'Informe o modelo. Exemplo: /car panto', 'error')
    elseif err == 'spawn_failed' then
        Helpers.notify(source, ('Falha ao spawnar "%s". Verifique o modelo.'):format(model or '?'), 'error')
    else
        Helpers.notify(source, 'Nao foi possivel spawnar o veiculo.', 'error')
    end
end

return Vehicles
