local peds = {}
local blips = {}
local zones = {}
local initialized = false

local function notify(description, ntype)
    exports.qbx_core:Notify(description, ntype or 'inform')
end

local function getSideJob()
    return LocalPlayer.state.sideJob
end

local function getPrimaryJobName()
    local pd = QBX and QBX.PlayerData
    local job = pd and pd.job
    return job and job.name or nil
end

local function canDoJob(jobName)
    jobName = jobName and tostring(jobName):lower() or nil
    if not jobName then return false end
    if getPrimaryJobName() == jobName then return true end
    return getSideJob() == jobName
end

exports('CanDoJob', canDoJob)
exports('HasSideJob', function(jobName)
    return getSideJob() == jobName
end)
exports('GetSideJob', getSideJob)

AddStateBagChangeHandler('sideJob', ('player:%s'):format(cache.serverId), function(_, _, value)
    TriggerEvent('domani_sidejobs:client:accessChanged', value)
end)

RegisterNetEvent('domani_sidejobs:client:guideToDepot', function(coords, label)
    if not coords then return end
    SetNewWaypoint(coords.x, coords.y)
    notify(
        'Siga o GPS até a Garagem Caminhoneiro. Pressione [E] em "Veículos" — não use "Abrir Garagem".',
        'inform'
    )
end)

---@param jobKey string
---@param cfg table
---@return table[]
local function buildTargetOptions(jobKey, cfg)
    return {
        {
            name = 'domani_sidejobs_start_' .. jobKey,
            icon = 'fa-solid fa-briefcase',
            label = ('Iniciar bico: %s'):format(cfg.label),
            distance = DomaniSideJobs.InteractDistance,
            canInteract = function()
                local primary = getPrimaryJobName()
                return primary ~= jobKey and getSideJob() ~= jobKey
            end,
            onSelect = function()
                TriggerServerEvent('domani_sidejobs:server:start', jobKey)
            end,
        },
        {
            name = 'domani_sidejobs_stop_' .. jobKey,
            icon = 'fa-solid fa-circle-xmark',
            label = ('Encerrar bico: %s'):format(cfg.label),
            distance = DomaniSideJobs.InteractDistance,
            canInteract = function()
                return getSideJob() == jobKey
            end,
            onSelect = function()
                TriggerServerEvent('domani_sidejobs:server:stop', jobKey)
            end,
        },
        {
            name = 'domani_sidejobs_info_' .. jobKey,
            icon = 'fa-solid fa-circle-info',
            label = cfg.label,
            distance = DomaniSideJobs.InteractDistance,
            onSelect = function()
                notify(cfg.description or cfg.label, 'inform')
            end,
        },
    }
end

local function spawnJobPed(jobKey, cfg)
    local model = joaat(cfg.model)
    lib.requestModel(model, 10000)

    local c = cfg.coords
    local ped = CreatePed(0, model, c.x, c.y, c.z - 1.0, c.w, false, true)
    SetModelAsNoLongerNeeded(model)

    if not DoesEntityExist(ped) then
        lib.print.warn(('[domani_sidejobs] Falha ao criar NPC do bico %s'):format(jobKey))
        return
    end

    SetEntityInvincible(ped, true)
    SetBlockingOfNonTemporaryEvents(ped, true)
    FreezeEntityPosition(ped, true)

    if cfg.scenario then
        TaskStartScenarioInPlace(ped, cfg.scenario, 0, true)
    end

    peds[jobKey] = ped
end

local function createJobZone(jobKey, cfg)
    local c = cfg.coords
    local zoneId = exports.ox_target:addBoxZone({
        name = 'domani_sidejobs_zone_' .. jobKey,
        coords = vec3(c.x, c.y, c.z),
        size = vec3(2.0, 2.0, 2.5),
        rotation = c.w,
        debug = false,
        options = buildTargetOptions(jobKey, cfg),
    })
    zones[jobKey] = zoneId
end

local function createJobBlip(jobKey, cfg)
    if not cfg.blip then return end

    local c = cfg.coords
    local blip = AddBlipForCoord(c.x, c.y, c.z)
    SetBlipSprite(blip, cfg.blip.sprite or 280)
    SetBlipDisplay(blip, 4)
    SetBlipScale(blip, cfg.blip.scale or 0.7)
    SetBlipColour(blip, cfg.blip.color or 5)
    SetBlipAsShortRange(blip, true)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentSubstringPlayerName(cfg.blip.label or ('Bico: ' .. cfg.label))
    EndTextCommandSetBlipName(blip)
    blips[jobKey] = blip
end

local function setupSideJobNpcs()
    if initialized then return end

    for jobKey, cfg in pairs(DomaniSideJobs.Jobs) do
        createJobBlip(jobKey, cfg)
        createJobZone(jobKey, cfg)
        spawnJobPed(jobKey, cfg)
    end

    initialized = true
end

local function cleanup()
    initialized = false

    for jobKey, ped in pairs(peds) do
        if ped and DoesEntityExist(ped) then
            DeleteEntity(ped)
        end
        peds[jobKey] = nil
    end

    for jobKey, zoneId in pairs(zones) do
        if zoneId then
            exports.ox_target:removeZone(zoneId)
        end
        zones[jobKey] = nil
    end

    for jobKey, blip in pairs(blips) do
        if blip and DoesBlipExist(blip) then
            RemoveBlip(blip)
        end
        blips[jobKey] = nil
    end
end

RegisterNetEvent('QBCore:Client:OnPlayerLoaded', function()
    setupSideJobNpcs()
end)

AddEventHandler('onResourceStart', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then return end
    if LocalPlayer.state.isLoggedIn then
        setupSideJobNpcs()
    end
end)

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then return end
    cleanup()
end)
