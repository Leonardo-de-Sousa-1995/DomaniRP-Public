local menuOpen = false
local sessionStart = nil

local function notify(msg, ntype)
    if lib and lib.notify then
        lib.notify({ title = Config.ServerName, description = msg, type = ntype or 'inform' })
    end
end

local function getPlayerData()
    local ok, pd = pcall(function()
        return exports.qbx_core:GetPlayerData()
    end)
    if not ok or not pd then
        pd = QBX and QBX.PlayerData or nil
    end
    return pd
end

local function formatMoney(amount)
    amount = tonumber(amount) or 0
    if lib and lib.math and lib.math.groupdigits then
        return lib.math.groupdigits(math.floor(amount))
    end
    local s = tostring(math.floor(amount))
    return s:reverse():gsub('(%d%d%d)', '%1.'):reverse():gsub('^%.', '')
end

local function getCharName(pd)
    if not pd or not pd.charinfo then return GetPlayerName(PlayerId()) or 'Jogador' end
    local first = pd.charinfo.firstname or pd.charinfo.firstName or ''
    local last = pd.charinfo.lastname or pd.charinfo.lastName or ''
    local full = ('%s %s'):format(first, last):gsub('^%s+', ''):gsub('%s+$', '')
    if full == '' then return GetPlayerName(PlayerId()) or 'Jogador' end
    return full
end

local function buildLocalPayload(serverData)
    local pd = getPlayerData()
    local money = pd and pd.money or {}
    local charinfo = pd and pd.charinfo or {}
    local job = pd and pd.job or {}
    local gang = pd and pd.gang or {}

    local jobLabel = job.label or 'Desempregado'
    local jobGrade = job.grade and job.grade.name or ''
    if jobGrade ~= '' and jobGrade ~= jobLabel then
        jobLabel = ('%s — %s'):format(jobLabel, jobGrade)
    end

    local gangLabel = 'Sem Facção'
    if gang.name and gang.name ~= 'none' and gang.name ~= '' then
        gangLabel = gang.label or gang.name
        local gangGrade = gang.grade and gang.grade.name or ''
        if gangGrade ~= '' then
            gangLabel = ('%s — %s'):format(gangLabel, gangGrade)
        end
    end

    return {
        name = getCharName(pd),
        serverId = GetPlayerServerId(PlayerId()),
        citizenid = pd and pd.citizenid or '—',
        phone = charinfo.phone or '—',
        birthdate = charinfo.birthdate or '—',
        cash = formatMoney(money.cash or 0),
        bank = formatMoney(money.bank or 0),
        dirty = formatMoney(serverData and serverData.dirty or 0),
        cashRaw = money.cash or 0,
        bankRaw = money.bank or 0,
        dirtyRaw = serverData and serverData.dirty or 0,
        job = jobLabel,
        gang = gangLabel,
        jobGrade = job.grade and job.grade.name or '—',
        ping = serverData and serverData.ping or 0,
        onlineTime = serverData and serverData.onlineTime or '00:00',
        online = serverData and serverData.online or { current = 0, max = 48 },
        mugshot = nil,
    }
end

local function captureMugshot()
    if GetResourceState('MugShotBase64') ~= 'started' then return nil end
    local ped = cache.ped or PlayerPedId()
    local ok, shot = pcall(function()
        return exports.MugShotBase64:GetMugShotBase64(ped, true)
    end)
    if ok and shot and shot ~= '' then return shot end
    return nil
end

local function setBlur(state)
    if not Config.ScreenBlur then return end
    if state then
        TriggerScreenblurFadeIn(250)
    else
        TriggerScreenblurFadeOut(250)
    end
end

local function setMenuFocus(state)
    SetNuiFocus(state, state)
    SetNuiFocusKeepInput(false)
end

local function sendMenuData()
    local serverData = lib.callback.await('domani_pausemenu:server:getData', false)
    local payload = buildLocalPayload(serverData)

    CreateThread(function()
        payload.mugshot = captureMugshot()
        SendNUIMessage({
            action = 'updateData',
            data = payload,
            config = {
                serverName = Config.ServerName,
                links = Config.Links,
                social = Config.Social,
                assets = Config.Assets,
                theme = Config.Theme,
                news = Config.News,
                announcements = Config.Announcements,
                cityEvents = Config.CityEvents,
                music = Config.AmbientMusic,
            },
        })
    end)

    SendNUIMessage({
        action = 'updateData',
        data = payload,
        config = {
            serverName = Config.ServerName,
            links = Config.Links,
            social = Config.Social,
            assets = Config.Assets,
            theme = Config.Theme,
            news = Config.News,
            announcements = Config.Announcements,
            cityEvents = Config.CityEvents,
            music = Config.AmbientMusic,
        },
    })
end

local function closeMenu()
    if not menuOpen then return end
    menuOpen = false
    setMenuFocus(false)
    setBlur(false)
    SendNUIMessage({ action = 'close' })
end

local function openMenu()
    if menuOpen then return end
    if IsPauseMenuActive() then SetPauseMenuActive(false) end
    if IsNuiFocused() then return end

    menuOpen = true
    setMenuFocus(true)
    setBlur(true)

    SendNUIMessage({ action = 'open' })
    sendMenuData()
end

local function toggleMenu()
    if menuOpen then
        closeMenu()
    else
        openMenu()
    end
end

--- Fecha o menu e abre o mapa nativo do GTA.
local function openNativeMap()
    closeMenu()
    Wait(200)
    ActivateFrontendMenu(GetHashKey('FE_MENU_VERSION_MP_PAUSE'), false, -1)
end

--- Fecha o menu e abre configurações nativas.
local function openNativeSettings()
    closeMenu()
    Wait(200)
    ActivateFrontendMenu(GetHashKey('FE_MENU_VERSION_LANDING_MENU'), false, -1)
end

RegisterNUICallback('close', function(_, cb)
    closeMenu()
    cb('ok')
end)

RegisterNUICallback('continue', function(_, cb)
    closeMenu()
    cb('ok')
end)

RegisterNUICallback('openMap', function(_, cb)
    openNativeMap()
    cb('ok')
end)

RegisterNUICallback('openSettings', function(_, cb)
    openNativeSettings()
    cb('ok')
end)

RegisterNUICallback('openInventory', function(_, cb)
    closeMenu()
    cb('ok')

    if GetResourceState('ox_inventory') ~= 'started' then return end

    CreateThread(function()
        local timeout = GetGameTimer() + 1000
        while IsNuiFocused() and GetGameTimer() < timeout do
            Wait(50)
        end
        Wait(100)
        exports.ox_inventory:openInventory()
    end)
end)

RegisterNUICallback('disconnect', function(_, cb)
    closeMenu()
    TriggerServerEvent('domani_pausemenu:server:disconnect')
    cb('ok')
end)

RegisterNUICallback('quitGame', function(_, cb)
    closeMenu()
    cb('ok')
    Wait(300)
    QuitGame()
end)

RegisterNUICallback('refresh', function(_, cb)
    sendMenuData()
    cb('ok')
end)

RegisterNetEvent('QBCore:Client:OnPlayerLoaded', function()
    sessionStart = GetGameTimer()
end)

RegisterNetEvent('QBCore:Player:SetPlayerData', function()
    if menuOpen then sendMenuData() end
end)

RegisterNetEvent('QBCore:Client:OnMoneyChange', function()
    if menuOpen then sendMenuData() end
end)

RegisterNetEvent('qbx_core:client:onJobUpdate', function()
    if menuOpen then sendMenuData() end
end)

RegisterNetEvent('qbx_core:client:onGangUpdate', function()
    if menuOpen then sendMenuData() end
end)

RegisterNetEvent('qbx_core:client:playerLoggedOut', function()
    closeMenu()
end)

AddEventHandler('onResourceStart', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    if LocalPlayer.state.isLoggedIn then
        sessionStart = GetGameTimer()
    end
end)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    if menuOpen then
        setMenuFocus(false)
        setBlur(false)
    end
end)

--- Desativa pause nativo.
if Config.DisableDefaultPause then
    CreateThread(function()
        while true do
            SetPauseMenuActive(false)
            Wait(0)
        end
    end)
end

--- ESC / P — abre menu customizado.
CreateThread(function()
    while true do
        Wait(0)

        if IsControlJustReleased(0, 200) or IsControlJustReleased(0, 199) then
            if not IsPauseMenuActive() and not IsNuiFocused() then
                toggleMenu()
            end
        end

        if menuOpen then
            DisableControlAction(0, 1, true)
            DisableControlAction(0, 2, true)
            DisableControlAction(0, 200, true)
            DisableControlAction(0, 199, true)
        end
    end
end)

RegisterCommand('domani_pause', toggleMenu, false)
RegisterKeyMapping('domani_pause', 'Abrir Pause Menu Domani', 'keyboard', Config.OpenKey or 'P')

--- Atualização periódica enquanto aberto.
CreateThread(function()
    while true do
        if menuOpen then
            sendMenuData()
            Wait(Config.RefreshInterval or 5000)
        else
            Wait(1000)
        end
    end
end)

exports('OpenPauseMenu', openMenu)
exports('ClosePauseMenu', closeMenu)
exports('IsPauseMenuOpen', function() return menuOpen end)
