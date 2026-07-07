--- Noclip staff — usa gameplay cam (sem RenderScriptCams).
--- Script camera + entidade invisivel descarregam o mundo em muitos PCs;
--- este modo mantem a camera normal e SetFocusEntity no ped/veiculo.

local noclipEnabled = false
local speed = 1.0
local maxSpeed = 32.0

local function setNoclipState(active)
    LocalPlayer.state:set('domani_noclip', active == true, false)
end

local function gameplayCamForward()
    local rot = GetGameplayCamRot(2)
    local rx = math.rad(rot.x)
    local rz = math.rad(rot.z)
    local c = math.abs(math.cos(rx))
    return vector3(-math.sin(rz) * c, math.cos(rz) * c, math.sin(rx))
end

local function gameplayCamRight(forward)
    local mag = math.sqrt(forward.x * forward.x + forward.y * forward.y)
    if mag < 0.001 then return vector3(1.0, 0.0, 0.0) end
    return vector3(forward.y / mag, -forward.x / mag, 0.0)
end

local function hideForNoclip(ent, ped, inVehicle)
    SetEntityVisible(ent, false, false)
    SetEntityAlpha(ent, 0, false)
    SetLocalPlayerInvisibleLocally(cache.playerId, true)
    if inVehicle then
        SetEntityVisible(ped, false, false)
        SetEntityAlpha(ped, 0, false)
    end
end

local function restoreEntity(ent, ped, wasInVehicle)
    if not ent or ent == 0 then return end

    SetLocalPlayerInvisibleLocally(cache.playerId, false)
    SetEntityVisible(ent, true, false)
    FreezeEntityPosition(ent, false)
    SetEntityCollision(ent, true, true)
    ResetEntityAlpha(ent)
    SetEntityInvincible(ent, false)

    SetEntityVisible(ped, true, false)
    FreezeEntityPosition(ped, false)
    SetEntityCollision(ped, true, true)
    ResetEntityAlpha(ped)
    SetEntityInvincible(ped, false)
    SetPedCanRagdoll(ped, true)
    SetEveryoneIgnorePlayer(cache.playerId, false)

    if wasInVehicle and DoesEntityExist(ent) and DoesEntityExist(ped) then
        SetPedIntoVehicle(ped, ent, -1)
    end
end

local function runNoclipLoop()
    CreateThread(function()
        local ped = cache.ped or PlayerPedId()
        local vehicle = cache.vehicle
        local inVehicle = vehicle and vehicle ~= 0
        local ent = inVehicle and vehicle or ped

        FreezeEntityPosition(ent, true)
        SetEntityCollision(ent, false, false)
        SetEntityInvincible(ent, true)
        SetEntityVelocity(ent, 0.0, 0.0, 0.0)

        if inVehicle then
            FreezeEntityPosition(ped, true)
            SetEntityCollision(ped, false, false)
        end

        SetPedCanRagdoll(ped, false)
        SetEveryoneIgnorePlayer(cache.playerId, true)
        hideForNoclip(ent, ped, inVehicle)

        while noclipEnabled do
            Wait(0)

            ped = cache.ped or PlayerPedId()
            vehicle = cache.vehicle
            inVehicle = vehicle and vehicle ~= 0
            ent = inVehicle and vehicle or ped

            SetFocusEntity(ent)
            hideForNoclip(ent, ped, inVehicle)

            if IsControlPressed(0, 17) then
                speed = math.min(speed + 0.1, maxSpeed)
            elseif IsControlPressed(0, 16) then
                speed = math.max(0.1, speed - 0.1)
            end

            local mult = 1.0
            if IsControlPressed(0, 209) then
                mult = 2.0
            elseif IsControlPressed(0, 19) then
                mult = 4.0
            elseif IsControlPressed(0, 36) then
                mult = 0.25
            end

            local step = speed * mult
            local pos = GetEntityCoords(ent)
            local fwd = gameplayCamForward()
            local right = gameplayCamRight(fwd)

            if IsControlPressed(0, 32) then pos = pos + fwd * step end
            if IsControlPressed(0, 33) then pos = pos - fwd * step end
            if IsControlPressed(0, 34) then pos = pos - right * step end
            if IsControlPressed(0, 35) then pos = pos + right * step end
            if IsControlPressed(0, 51) then pos = pos + vector3(0.0, 0.0, step * 0.5) end
            if IsControlPressed(0, 52) then pos = pos - vector3(0.0, 0.0, step * 0.5) end

            SetEntityCoordsNoOffset(ent, pos.x, pos.y, pos.z, false, false, false)
            SetEntityVelocity(ent, 0.0, 0.0, 0.0)

            local heading = GetGameplayCamRot(2).z
            SetEntityHeading(ent, heading)

            if inVehicle then
                SetEntityCoordsNoOffset(ped, pos.x, pos.y, pos.z, false, false, false)
                SetEntityHeading(ped, heading)
            end

            DisableControlAction(0, 24, true)
            DisableControlAction(0, 25, true)
            DisableControlAction(0, 44, true)
            DisableControlAction(0, 37, true)
            DisablePlayerFiring(cache.playerId, true)
        end

        ClearFocus()
        restoreEntity(ent, ped, inVehicle)
        setNoclipState(false)
    end)
end

local function toggleNoClipMode()
    noclipEnabled = not noclipEnabled
    setNoclipState(noclipEnabled)

    if noclipEnabled then
        SetNuiFocus(false, false)
        SetNuiFocusKeepInput(false)
        runNoclipLoop()
        lib.notify({ title = 'Domani Admin', description = 'Noclip ativado (WASD + mouse)', type = 'success' })
    else
        lib.notify({ title = 'Domani Admin', description = 'Noclip desativado', type = 'inform' })
    end
end

RegisterNetEvent('domani_admin:client:ToggleNoClip', toggleNoClipMode)
RegisterNetEvent('qbx_admin:client:ToggleNoClip', toggleNoClipMode)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    if not noclipEnabled then return end

    noclipEnabled = false
    setNoclipState(false)
    ClearFocus()
    restoreEntity(cache.vehicle or cache.ped, cache.ped or PlayerPedId(), cache.vehicle ~= nil)
end)

exports('IsNoclipActive', function()
    return noclipEnabled
end)
