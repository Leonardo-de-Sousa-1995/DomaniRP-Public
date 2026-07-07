-----------------------------------------------------------------------------------------------------------------------------------------
-- DOMANI STAFF PANEL - CLIENT QBOX
-----------------------------------------------------------------------------------------------------------------------------------------

local panelOpen = false
local requestOpen = false
local reviewOpen = false
local refreshSeconds = 15
local spectating = false
local spectateTarget = nil
local specCam = nil
local specAnchor = nil
local specReturnPos = nil
local specStreamDir = nil
local specStreamDistance = 260.0
local specHeading = 0.0
local specYaw = 0.0
local specPitch = 25.0
local specRadius = 6.0

--- Orbita livre em torno do alvo (yaw = horizontal, pitch = vertical).
local function getOrbitCameraPosition(focus, distance, yawDeg, pitchDeg)
    local yaw = yawDeg * math.pi / 180.0
    local pitch = pitchDeg * math.pi / 180.0
    local cosPitch = math.cos(pitch)

    return vector3(
        focus.x + distance * cosPitch * math.sin(yaw),
        focus.y + distance * cosPitch * math.cos(yaw),
        focus.z + distance * math.sin(pitch)
    )
end

local function getSpectateFocus(targetPed)
    local coords = GetEntityCoords(targetPed)
    local height = tonumber(DomaniStaffPanel.SpectateFocusHeight) or 0.65
    return vector3(coords.x, coords.y, coords.z + height)
end

local function closePanelForWorldAction()
    if not panelOpen and not requestOpen and not reviewOpen then return end

    panelOpen = false
    requestOpen = false
    reviewOpen = false
    SetNuiFocus(false, false)
    SetNuiFocusKeepInput(false)
    SendNUIMessage({ type = 'forceClose' })
    TriggerServerEvent('domani_staffpanel:server:closePanel')
end

local function disableSpecControls()
    local controls = {
        0, 24, 25, 30, 31, 32, 33, 34, 35, 36, 37, 44, 45, 47, 58, 140, 141, 142, 143, 257, 263, 264,
    }

    for i = 1, #controls do
        DisableControlAction(0, controls[i], true)
    end

    -- Mouse look livre para orbitar a câmera
    EnableControlAction(0, 1, true)
    EnableControlAction(0, 2, true)
    EnableControlAction(0, 241, true)
    EnableControlAction(0, 242, true)
end

local function stopSpectate()
    if not spectating then return end

    spectating = false
    spectateTarget = nil

    local ped = PlayerPedId()

    if specCam and DoesCamExist(specCam) then
        RenderScriptCams(false, false, 0, true, true)
        DestroyCam(specCam, false)
        specCam = nil
    end

    if NetworkIsInSpectatorMode() then
        NetworkSetInSpectatorMode(false, ped)
    end

    SetEntityVisible(ped, true, false)
    SetEntityCollision(ped, true, true)
    FreezeEntityPosition(ped, false)

    if specReturnPos then
        SetEntityCoords(ped, specReturnPos.x, specReturnPos.y, specReturnPos.z, false, false, false, true)
        SetEntityHeading(ped, specHeading)
    end

    ClearFocus()

    specAnchor = nil
    specReturnPos = nil
    specStreamDir = nil
    notify('Spectate finalizado.', 'inform')
end

local function resolveGroundZ(x, y, z)
    local found, groundZ = GetGroundZFor_3dCoord(x, y, z + 80.0, false)
    if found then return groundZ + 0.8 end
    return z
end

local function updateStreamAnchor(targetCoords)
    if not specStreamDir or not specStreamDistance or not targetCoords then return end

    local ax = targetCoords.x + specStreamDir.x * specStreamDistance
    local ay = targetCoords.y + specStreamDir.y * specStreamDistance
    local az = resolveGroundZ(ax, ay, targetCoords.z + specStreamDir.z * specStreamDistance)

    specAnchor = vector3(ax, ay, az)
end

local function maintainSpecAnchor()
    if not specAnchor then return end

    local ped = PlayerPedId()
    SetEntityCoordsNoOffset(ped, specAnchor.x, specAnchor.y, specAnchor.z, false, false, false)
    FreezeEntityPosition(ped, true)
    SetEntityVisible(ped, false, false)
    SetEntityCollision(ped, false, false)
    SetEntityInvincible(ped, true)
end

local function updateSpecCamera(targetPed)
    if not targetPed or targetPed == 0 or not DoesEntityExist(targetPed) then return false end

    local focus = getSpectateFocus(targetPed)
    RequestCollisionAtCoord(focus.x, focus.y, focus.z)

    local sens = tonumber(DomaniStaffPanel.SpectateLookSensitivity) or 5.0
    local xMag = GetControlNormal(0, 1)
    local yMag = GetControlNormal(0, 2)

    specYaw = specYaw - xMag * sens
    if specYaw >= 360.0 then specYaw = specYaw - 360.0 end
    if specYaw < 0.0 then specYaw = specYaw + 360.0 end

    specPitch = specPitch + yMag * sens
    local pitchMin = tonumber(DomaniStaffPanel.SpectatePitchMin) or -80.0
    local pitchMax = tonumber(DomaniStaffPanel.SpectatePitchMax) or 80.0
    specPitch = math.max(pitchMin, math.min(pitchMax, specPitch))

    local minDist = DomaniStaffPanel.SpectateMinDistance or 2.5
    local maxDist = DomaniStaffPanel.SpectateMaxDistance or 35.0
    if IsDisabledControlPressed(0, 241) or IsControlPressed(0, 241) then
        specRadius = math.max(minDist, specRadius - 0.25)
    end
    if IsDisabledControlPressed(0, 242) or IsControlPressed(0, 242) then
        specRadius = math.min(maxDist, specRadius + 0.25)
    end

    if not specCam or not DoesCamExist(specCam) then
        specCam = CreateCam('DEFAULT_SCRIPTED_CAMERA', true)
        SetCamActive(specCam, true)
        RenderScriptCams(true, false, 0, true, true)
    end

    local camPos = getOrbitCameraPosition(focus, specRadius, specYaw, specPitch)
    SetCamCoord(specCam, camPos.x, camPos.y, camPos.z)
    PointCamAtCoord(specCam, focus.x, focus.y, focus.z)

    return true
end

local function runSpectateLoop()
    CreateThread(function()
        while spectating do
            Wait(0)

            local targetPlayer = GetPlayerFromServerId(spectateTarget)
            if targetPlayer == -1 then
                notify('Alvo fora de stream. Spectate encerrado.', 'error')
                stopSpectate()
                break
            end

            local targetPed = GetPlayerPed(targetPlayer)
            if targetPed and targetPed ~= 0 and DoesEntityExist(targetPed) then
                SetFocusEntity(targetPed)
                updateStreamAnchor(GetEntityCoords(targetPed))
            end

            maintainSpecAnchor()
            disableSpecControls()

            if not updateSpecCamera(targetPed) then
                Wait(250)
            end
        end

        local ped = PlayerPedId()
        SetEntityInvincible(ped, false)
    end)
end

local function startSpectate(payload)
    local targetSource = type(payload) == 'table' and tonumber(payload.targetId) or tonumber(payload)
    if not targetSource then return end

    if spectating then
        stopSpectate()
        Wait(50)
    end

    closePanelForWorldAction()

    local ped = PlayerPedId()

    if type(payload) == 'table' and payload.returnCoords then
        specReturnPos = vector3(payload.returnCoords.x, payload.returnCoords.y, payload.returnCoords.z)
        specHeading = payload.returnCoords.heading or GetEntityHeading(ped)
    else
        local coords = GetEntityCoords(ped)
        specReturnPos = vector3(coords.x, coords.y, coords.z)
        specHeading = GetEntityHeading(ped)
    end

    if type(payload) == 'table' and payload.streamDir then
        specStreamDir = vector3(payload.streamDir.x, payload.streamDir.y, payload.streamDir.z)
        specStreamDistance = tonumber(payload.streamDistance) or 260.0
    else
        specStreamDir = vector3(1.0, 0.0, 0.0)
        specStreamDistance = tonumber(DomaniStaffPanel.SpectateStreamDistance or 280.0)
            - tonumber(DomaniStaffPanel.SpectateStreamMargin or 20.0)
    end

    specPitch = tonumber(DomaniStaffPanel.SpectateDefaultPitch) or 25.0
    specRadius = DomaniStaffPanel.SpectateDefaultDistance or 6.0

    local targetPlayer = -1
    for _ = 1, 60 do
        targetPlayer = GetPlayerFromServerId(targetSource)
        if targetPlayer ~= -1 then break end
        Wait(100)
    end

    if targetPlayer == -1 then
        notify('Não foi possível sincronizar o alvo. Tente novamente.', 'error')
        return
    end

    local targetPed = GetPlayerPed(targetPlayer)
    if not targetPed or targetPed == 0 or not DoesEntityExist(targetPed) then
        notify('Não foi possível localizar o player para spectate.', 'error')
        return
    end

    updateStreamAnchor(GetEntityCoords(targetPed))
    maintainSpecAnchor()

    local from = specAnchor or GetEntityCoords(ped)
    local tCoords = GetEntityCoords(targetPed)
    local dx = tCoords.x - from.x
    local dy = tCoords.y - from.y
    if math.abs(dx) > 0.01 or math.abs(dy) > 0.01 then
        specYaw = math.deg(math.atan2(dx, dy))
        if specYaw < 0.0 then specYaw = specYaw + 360.0 end
    else
        specYaw = specHeading
    end

    spectating = true
    spectateTarget = targetSource

    if not updateSpecCamera(targetPed) then
        spectating = false
        spectateTarget = nil
        specAnchor = nil
        specReturnPos = nil
        specStreamDir = nil
        SetEntityVisible(ped, true, false)
        SetEntityCollision(ped, true, true)
        FreezeEntityPosition(ped, false)
        SetEntityInvincible(ped, false)
        notify('Não foi possível iniciar o spectate.', 'error')
        return
    end

    runSpectateLoop()

    local cancelKey = DomaniStaffPanel.SpectateCancelKey or 'F6'
    notify(('Spectate: mouse = orbitar | scroll = zoom | %s = sair'):format(cancelKey), 'success')
end

local function setNuiFocus(state)
    SetNuiFocus(state, state)
    SetNuiFocusKeepInput(false)
end

local function notify(description, ntype)
    if lib and lib.notify then
        lib.notify({ title = 'Domani Staff', description = description, type = ntype or 'inform' })
    else
        print('[Domani Staff] '..tostring(description))
    end
end

local function trim(value)
    return (tostring(value or ''):gsub('^%s+', ''):gsub('%s+$', ''))
end

local function getLocalCharName()
    local pd = QBX and QBX.PlayerData or nil
    if not pd then
        local ok, data = pcall(function()
            return exports.qbx_core:GetPlayerData()
        end)
        if ok then pd = data end
    end

    if pd and pd.charinfo then
        local first = pd.charinfo.firstname or pd.charinfo.firstName or ''
        local last = pd.charinfo.lastname or pd.charinfo.lastName or ''
        local full = trim(first .. ' ' .. last)
        if full ~= '' then return full end
    end

    return GetPlayerName(PlayerId()) or 'Staff'
end

local function captureStaffMugshot()
    local ped = cache and cache.ped or PlayerPedId()
    local ok, mugShot = pcall(function()
        return exports.MugShotBase64:GetMugShotBase64(ped, true)
    end)

    if ok and mugShot and mugShot ~= '' then
        return mugShot
    end

    return nil
end

local function sendStaffProfile(label)
    SendNUIMessage({
        type = 'staffProfile',
        name = getLocalCharName(),
        label = label,
        mugshot = captureStaffMugshot(),
    })
end


RegisterNetEvent('domani_staffpanel:client:openPanel', function(data)
    panelOpen = true
    refreshSeconds = data and data.refreshSeconds or (DomaniStaffPanel.RefreshSeconds or 15)
    setNuiFocus(true)

    local previewName = getLocalCharName()
    SendNUIMessage({
        type = 'openPanel',
        preview = { name = previewName, label = '—' },
    })

    CreateThread(function()
        sendStaffProfile('—')
    end)
end)

RegisterNetEvent('domani_staffpanel:client:updatePanel', function(payload)
    SendNUIMessage(payload)

    if payload and payload.staff then
        SendNUIMessage({
            type = 'staffProfile',
            name = payload.staff.name or getLocalCharName(),
            label = payload.staff.label,
        })
    end
end)

RegisterNetEvent('domani_staffpanel:client:openRequest', function()
    requestOpen = true
    setNuiFocus(true)
    SendNUIMessage({ type = 'openRequest' })
end)

RegisterNetEvent('domani_staffpanel:client:openReview', function(data)
    reviewOpen = true
    setNuiFocus(true)
    SendNUIMessage({ type = 'openReview', data = data })
end)

RegisterNetEvent('domani_staffpanel:client:runSpec', function(payload)
    startSpectate(payload)
end)

RegisterNetEvent('domani_staffpanel:client:teleportCoords', function(coords)
    if not coords then return end
    SetEntityCoords(PlayerPedId(), coords.x + 1.0, coords.y + 1.0, coords.z, false, false, false, true)
end)

RegisterNetEvent('domani_staffpanel:client:prepareOpenInventory', function(targetId)
    panelOpen = false
    requestOpen = false
    reviewOpen = false
    setNuiFocus(false)
    SendNUIMessage({ type = 'forceClose' })

    if GetResourceState('ox_inventory') == 'started' then
        pcall(function()
            exports.ox_inventory:closeInventory()
        end)
    end

    targetId = tonumber(targetId)
    if not targetId then return end

    SetTimeout(350, function()
        TriggerServerEvent('domani_staffpanel:server:executeOpenInventory', targetId)
    end)
end)

RegisterNetEvent('domani_staffpanel:client:teleportToSource', function(targetSource)
    targetSource = tonumber(targetSource)
    if not targetSource then return end

    local targetPlayer = GetPlayerFromServerId(targetSource)
    if targetPlayer == -1 then
        notify('Player fora da sua área de stream. Tente se aproximar e usar novamente.', 'error')
        return
    end

    local targetPed = GetPlayerPed(targetPlayer)
    if not targetPed or targetPed == 0 then
        notify('Não foi possível localizar o player.', 'error')
        return
    end

    local coords = GetEntityCoords(targetPed)
    SetEntityCoords(PlayerPedId(), coords.x + 1.0, coords.y + 1.0, coords.z, false, false, false, true)
end)

local function openRequestModal()
    requestOpen = true
    setNuiFocus(true)
    SendNUIMessage({ type = 'openRequest' })
end

RegisterCommand(DomaniStaffPanel.RequestCommand or 'chamado', openRequestModal, false)
for _, command in ipairs(DomaniStaffPanel.RequestAliases or {}) do
    RegisterCommand(command, openRequestModal, false)
end

local lastOpenAttempt = 0

local function openPanelCommand()
    local now = GetGameTimer()
    if now - lastOpenAttempt < 750 then return end
    lastOpenAttempt = now
    TriggerServerEvent('domani_staffpanel:server:openPanel')
end

RegisterCommand(DomaniStaffPanel.OpenCommand or 'dashboard', openPanelCommand, false)
for _, command in ipairs(DomaniStaffPanel.OpenAliases or {}) do
    RegisterCommand(command, openPanelCommand, false)
end

RegisterKeyMapping(DomaniStaffPanel.OpenCommand or 'dashboard', 'Abrir Painel Staff Domani', 'keyboard', DomaniStaffPanel.OpenKey or 'F1')

--- Saída de emergência: libera o foco NUI caso o painel trave (rode no F8).
local function forceReleaseFocus()
    panelOpen = false
    requestOpen = false
    reviewOpen = false
    SetNuiFocus(false, false)
    SetNuiFocusKeepInput(false)
    SendNUIMessage({ type = 'forceClose' })
    TriggerServerEvent('domani_staffpanel:server:closePanel')
    notify('Foco da interface liberado.', 'inform')
end

RegisterCommand('domani_unfocus', forceReleaseFocus, false)
RegisterKeyMapping('domani_unfocus', 'Liberar foco da interface (emergência)', 'keyboard', DomaniStaffPanel.UnfocusKey or 'DELETE')

RegisterCommand('stopspec', function()
    stopSpectate()
end, false)

RegisterCommand('domani_stopspec', function()
    stopSpectate()
end, false)

RegisterKeyMapping(
    'domani_stopspec',
    'Cancelar Spectate Staff',
    'keyboard',
    DomaniStaffPanel.SpectateCancelKey or 'F6'
)

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then return end
    if spectating then stopSpectate() end
end)

RegisterNUICallback('copyDiscord', function(data, cb)
    local text = trim(tostring(data and data.discord or ''))
    if text ~= '' and text ~= '-' then
        lib.setClipboard(text)
        lib.notify({ title = 'Domani Staff', description = 'Discord ID copiado.', type = 'success' })
    end
    cb({ ok = true })
end)

RegisterNUICallback('copyText', function(data, cb)
    local text = trim(tostring(data and data.text or ''))
    if text ~= '' and text ~= '-' then
        lib.setClipboard(text)
        local label = trim(tostring(data and data.label or 'Texto'))
        lib.notify({ title = 'Domani Staff', description = ('%s copiado.'):format(label), type = 'success' })
    end
    cb({ ok = true })
end)

RegisterNUICallback('close', function(_, cb)
    panelOpen = false
    requestOpen = false
    reviewOpen = false
    setNuiFocus(false)
    TriggerServerEvent('domani_staffpanel:server:closePanel')
    cb({ ok = true })
end)

RegisterNUICallback('submitCall', function(data, cb)
    local message = data and data.message or ''
    TriggerServerEvent('domani_staffpanel:server:createCall', message)
    requestOpen = false
    panelOpen = false
    setNuiFocus(false)
    cb({ ok = true })
end)

RegisterNUICallback('acceptCall', function(data, cb)
    TriggerServerEvent('domani_staffpanel:server:acceptCall', data and data.callId)
    cb({ ok = true })
end)

RegisterNUICallback('tpCall', function(data, cb)
    TriggerServerEvent('domani_staffpanel:server:tpCall', data and data.callId)
    cb({ ok = true })
end)

RegisterNUICallback('finishCall', function(data, cb)
    TriggerServerEvent('domani_staffpanel:server:finishCall', data and data.callId)
    cb({ ok = true })
end)

RegisterNUICallback('specCall', function(data, cb)
    setNuiFocus(false)
    TriggerServerEvent('domani_staffpanel:server:requestSpec', data and data.targetId)
    cb({ ok = true })
end)

RegisterNUICallback('submitReview', function(data, cb)
    TriggerServerEvent('domani_staffpanel:server:submitReview', data and data.staffScore, data and data.cityScore)
    reviewOpen = false
    setNuiFocus(false)
    cb({ ok = true })
end)

RegisterNUICallback('groupTp', function(data, cb)
    TriggerServerEvent('domani_staffpanel:server:groupTp', data and data.targetId)
    cb({ ok = true })
end)

RegisterNUICallback('groupSpec', function(data, cb)
    setNuiFocus(false)
    TriggerServerEvent('domani_staffpanel:server:groupSpec', data and data.targetId)
    cb({ ok = true })
end)

RegisterNUICallback('giveItemToPlayer', function(data, cb)
    TriggerServerEvent('domani_staffpanel:server:giveItemToPlayer', data and data.targetId, data and data.itemName, data and data.amount)
    cb({ ok = true })
end)

RegisterNUICallback('openPlayerInventory', function(data, cb)
    panelOpen = false
    setNuiFocus(false)
    TriggerServerEvent('domani_staffpanel:server:openPlayerInventory', data and data.targetId)
    cb({ ok = true })
end)

RegisterNUICallback('requestVehicles', function(_, cb)
    TriggerServerEvent('domani_staffpanel:server:requestVehicles')
    cb({ ok = true })
end)

RegisterNetEvent('domani_staffpanel:client:vehicleCatalog', function(categories)
    SendNUIMessage({ type = 'vehicleCatalog', vehicles = categories or {} })
end)

RegisterNUICallback('spawnVehicle', function(data, cb)
    cb({ ok = true })

    local model = data and tostring(data.model or '')
    if not model or model == '' then return end
    local label = (data and data.label and data.label ~= '') and data.label or model

    -- Fecha o painel e libera o foco ANTES de qualquer diálogo, evitando foco preso.
    panelOpen = false
    requestOpen = false
    reviewOpen = false
    setNuiFocus(false)
    SendNUIMessage({ type = 'forceClose' })
    TriggerServerEvent('domani_staffpanel:server:closePanel')

    CreateThread(function()
        Wait(150)
        local confirm = lib.alertDialog({
            header = 'Spawnar veículo',
            content = ('Deseja spawnar **%s**?\n\nVocê será colocado dentro dele.'):format(label),
            centered = true,
            cancel = true,
            labels = { confirm = 'Spawnar', cancel = 'Cancelar' },
        })

        if confirm ~= 'confirm' then return end

        TriggerServerEvent('domani_admin:server:requestCar', model)
    end)
end)

RegisterNUICallback('refresh', function(_, cb)
    TriggerServerEvent('domani_staffpanel:server:requestRefresh')
    cb({ ok = true })
end)

CreateThread(function()
    while true do
        if panelOpen then
            TriggerServerEvent('domani_staffpanel:server:requestRefresh')
            Wait((refreshSeconds or 15) * 1000)
        else
            Wait(1000)
        end
    end
end)
