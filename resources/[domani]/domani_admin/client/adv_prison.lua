local AdvConfig = DomaniAdvConfig

local inAdvPrison = false
local sentenceEnd = 0
local advLabel = ''
local savedAppearance = nil
local prisonLoopRunning = false
local timerThreadRunning = false

local function getCloudTime()
    return GetCloudTimeAsInt()
end

local function notify(description, ntype)
    lib.notify({ title = 'Pena ADV Domani', description = description, type = ntype or 'inform' })
end

local function getRemainingSeconds()
    if sentenceEnd <= 0 then return 0 end
    return math.max(0, sentenceEnd - getCloudTime())
end

local function formatTime(totalSeconds)
    totalSeconds = math.max(0, math.floor(totalSeconds))
    local hours = math.floor(totalSeconds / 3600)
    local minutes = math.floor((totalSeconds % 3600) / 60)
    local seconds = totalSeconds % 60
    if hours > 0 then
        return ('%02d:%02d:%02d'):format(hours, minutes, seconds)
    end
    return ('%02d:%02d'):format(minutes, seconds)
end

local function saveAppearance()
    if GetResourceState('illenium-appearance') ~= 'started' then return end
    local ped = cache.ped or PlayerPedId()
    savedAppearance = exports['illenium-appearance']:getPedAppearance(ped)
    TriggerServerEvent('domani_admin:server:advSaveAppearance', json.encode(savedAppearance))
end

local function applyPrisonOutfit()
    local ped = cache.ped or PlayerPedId()
    local outfit = IsPedModel(ped, `mp_m_freemode_01`) and AdvConfig.outfits.male or AdvConfig.outfits.female

    SetPedComponentVariation(ped, 1, outfit.mask.item, outfit.mask.texture, 0)
    SetPedComponentVariation(ped, 3, outfit.arms.item, outfit.arms.texture, 0)
    SetPedComponentVariation(ped, 4, outfit.pants.item, outfit.pants.texture, 0)
    SetPedComponentVariation(ped, 6, outfit.shoes.item, outfit.shoes.texture, 0)
    SetPedComponentVariation(ped, 7, outfit.accessories.item, outfit.accessories.texture, 0)
    SetPedComponentVariation(ped, 8, outfit.shirt.item, outfit.shirt.texture, 0)
    SetPedComponentVariation(ped, 11, outfit.jacket.item, outfit.jacket.texture, 0)
end

local function restoreAppearance()
    if savedAppearance and GetResourceState('illenium-appearance') == 'started' then
        exports['illenium-appearance']:setPlayerAppearance(savedAppearance)
        savedAppearance = nil
        return
    end

    if GetResourceState('illenium-appearance') == 'started' then
        TriggerEvent('illenium-appearance:client:reloadSkin')
    end
end

local function disablePhoneAndRadio()
    if GetResourceState('qb-phone') == 'started' then
        pcall(function() exports['qb-phone']:closePhone() end)
    elseif GetResourceState('npwd') == 'started' then
        exports.npwd:setPhoneVisible(false)
    end

    LocalPlayer.state:set('disableRadio', 1, true)
    LocalPlayer.state:set('canUseWeapons', false, true)

    TriggerEvent('ox_inventory:disarm', true)
end

local function enablePhoneAndRadio()
    if GetResourceState('npwd') == 'started' then
        exports.npwd:setPhoneVisible(true)
    end

    LocalPlayer.state:set('disableRadio', 0, true)
    LocalPlayer.state:set('canUseWeapons', true, true)
end

local function lockPlayerControls()
    CreateThread(function()
        while inAdvPrison do
            DisableControlAction(0, 24, true)
            DisableControlAction(0, 25, true)
            DisableControlAction(0, 47, true)
            DisableControlAction(0, 58, true)
            DisableControlAction(0, 37, true)
            DisableControlAction(0, 140, true)
            DisableControlAction(0, 141, true)
            DisableControlAction(0, 142, true)
            DisableControlAction(0, 143, true)
            DisableControlAction(0, 75, true)
            DisableControlAction(27, 75, true)
            DisablePlayerFiring(cache.playerId, true)
            Wait(0)
        end
    end)
end

local function hideTimerUI()
    if timerThreadRunning then
        lib.hideTextUI()
        timerThreadRunning = false
    end
end

local function syncRemainingFromServer()
    local synced = lib.callback.await('domani_admin:server:getAdvRemaining', false)
    if synced and synced > 0 then
        sentenceEnd = getCloudTime() + synced
    end
end

local function startTimerUI()
    if timerThreadRunning then return end
    timerThreadRunning = true

    CreateThread(function()
        while inAdvPrison do
            local remaining = getRemainingSeconds()
            if remaining <= 0 then
                hideTimerUI()
                break
            end

            lib.showTextUI(
                ('PENA ADV DOMANI\n%s\n%s'):format(formatTime(remaining), advLabel),
                { position = 'top-center', icon = 'clock' }
            )

            Wait(1000)
        end
    end)
end

local function prisonBoundaryLoop()
    if prisonLoopRunning then return end
    prisonLoopRunning = true

    CreateThread(function()
        local prison = AdvConfig.prison
        while inAdvPrison do
            local remaining = getRemainingSeconds()
            if remaining <= 0 then
                TriggerServerEvent('domani_admin:server:advReleaseRequest')
                break
            end

            local ped = cache.ped or PlayerPedId()
            local coords = GetEntityCoords(ped)
            if #(coords - prison.coords) > prison.radius then
                SetEntityCoords(ped, prison.coords.x, prison.coords.y, prison.coords.z, false, false, false, false)
                SetEntityHeading(ped, prison.heading)
                notify('Voce nao pode sair da penitenciaria durante a ADV.', 'error')
            end

            if GetSelectedPedWeapon(ped) ~= `WEAPON_UNARMED` then
                TriggerEvent('ox_inventory:disarm', true)
                SetCurrentPedWeapon(ped, `WEAPON_UNARMED`, true)
            end

            Wait(1500)
        end

        prisonLoopRunning = false
    end)
end

local function teleportToPrison()
    local ped = cache.ped or PlayerPedId()
    local prison = AdvConfig.prison

    DoScreenFadeOut(400)
    while not IsScreenFadedOut() do Wait(10) end

    SetEntityCoords(ped, prison.coords.x, prison.coords.y, prison.coords.z, false, false, false, false)
    SetEntityHeading(ped, prison.heading)
    applyPrisonOutfit()

    Wait(300)
    DoScreenFadeIn(500)
end

local function enterAdvPrison(data)
    if inAdvPrison then
        sentenceEnd = tonumber(data.sentenceEnd) or sentenceEnd
        advLabel = data.advLabel or advLabel
        notify(('Pena ADV atualizada: %s.'):format(advLabel), 'error')
        return
    end

    inAdvPrison = true
    sentenceEnd = tonumber(data.sentenceEnd) or 0
    advLabel = data.advLabel or 'Advertencia'

    if getRemainingSeconds() <= 0 then
        syncRemainingFromServer()
    end

    LocalPlayer.state:set('domaniAdvPrison', true, true)

    if data.savedAppearance and type(data.savedAppearance) == 'string' then
        local decoded = json.decode(data.savedAppearance)
        if decoded then savedAppearance = decoded end
    end

    if not savedAppearance then
        saveAppearance()
    end

    teleportToPrison()

    disablePhoneAndRadio()
    lockPlayerControls()
    startTimerUI()
    prisonBoundaryLoop()

    notify(('Voce cumprira pena por: %s'):format(advLabel), 'error')
end

local function exitAdvPrison(reason)
    if not inAdvPrison then return end

    inAdvPrison = false
    sentenceEnd = 0
    advLabel = ''

    hideTimerUI()

    LocalPlayer.state:set('domaniAdvPrison', false, true)
    enablePhoneAndRadio()

    local release = AdvConfig.prison.release
    local ped = cache.ped or PlayerPedId()

    DoScreenFadeOut(500)
    while not IsScreenFadedOut() do Wait(10) end

    SetEntityCoords(ped, release.x, release.y, release.z, false, false, false, false)
    SetEntityHeading(ped, release.w)

    restoreAppearance()
    Wait(400)
    DoScreenFadeIn(700)

    if reason == 'staff_remove' then
        notify('Sua ADV foi removida pela administracao.', 'inform')
    else
        notify('Sua pena de ADV foi cumprida. Seja mais cuidadoso.', 'success')
    end
end

RegisterNetEvent('domani_admin:client:advStartSentence', function(data)
    if type(data) ~= 'table' then return end
    enterAdvPrison(data)
end)

RegisterNetEvent('domani_admin:client:advRelease', function(reason)
    exitAdvPrison(reason or 'finished')
end)

CreateThread(function()
    while true do
        if inAdvPrison then
            syncRemainingFromServer()
            Wait(15000)
        else
            Wait(2000)
        end
    end
end)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    if inAdvPrison then
        hideTimerUI()
        enablePhoneAndRadio()
        LocalPlayer.state:set('domaniAdvPrison', false, true)
    end
end)

exports('IsAdvPrison', function()
    return inAdvPrison
end)
