local function notify(src, description, ntype)
    exports.qbx_core:Notify(src, description, ntype or 'inform')
end

local function getSideJobState(src)
    return Player(src).state.sideJob
end

--- Emprego principal OU bico ativo
local function canDoJob(src, jobName)
    src = tonumber(src)
    jobName = jobName and tostring(jobName):lower() or nil
    if not src or not jobName then return false end

    local player = exports.qbx_core:GetPlayer(src)
    if player and player.PlayerData.job and player.PlayerData.job.name == jobName then
        return true
    end

    return getSideJobState(src) == jobName
end

exports('CanDoJob', canDoJob)
exports('HasSideJob', function(src, jobName)
    return getSideJobState(src) == jobName
end)
exports('GetSideJob', function(src)
    return getSideJobState(src)
end)

local function clearSideJob(src)
    src = tonumber(src)
    if not src then return end
    if not getSideJobState(src) then return end
    Player(src).state:set('sideJob', nil, true)
    TriggerClientEvent('domani_sidejobs:client:accessChanged', src, nil)
end

local function setSideJob(src, jobName)
    Player(src).state:set('sideJob', jobName, true)
    TriggerClientEvent('domani_sidejobs:client:accessChanged', src, jobName)
end

RegisterNetEvent('domani_sidejobs:server:start', function(jobName)
    local src = source
    jobName = jobName and tostring(jobName):lower() or nil
    if not jobName or not DomaniSideJobs.Jobs[jobName] then
        notify(src, 'Bico inválido.', 'error')
        return
    end

    local player = exports.qbx_core:GetPlayer(src)
    if not player then return end

    if player.PlayerData.job and player.PlayerData.job.name == jobName then
        notify(src, 'Você já trabalha nessa função como emprego principal. Vá direto ao depósito.', 'inform')
        return
    end

    local current = getSideJobState(src)
    if current and current ~= jobName then
        notify(src, ('Encerre o bico de %s antes de iniciar outro.'):format(DomaniSideJobs.Jobs[current].label), 'error')
        return
    end

    if current == jobName then
        notify(src, 'Este bico já está ativo.', 'inform')
        return
    end

    setSideJob(src, jobName)
    local cfg = DomaniSideJobs.Jobs[jobName]
    notify(src, ('Bico iniciado: %s.'):format(cfg.label), 'success')

    if cfg.vehicleCoords then
        TriggerClientEvent('domani_sidejobs:client:guideToDepot', src, cfg.vehicleCoords, cfg.label)
    else
        notify(src, 'Vá ao depósito marcado no mapa.', 'inform')
    end
end)

RegisterNetEvent('domani_sidejobs:server:stop', function(jobName)
    local src = source
    jobName = jobName and tostring(jobName):lower() or nil
    local current = getSideJobState(src)

    if not current then
        notify(src, 'Você não está em nenhum bico.', 'error')
        return
    end

    if jobName and current ~= jobName then
        notify(src, 'Este não é o bico ativo no momento.', 'error')
        return
    end

    clearSideJob(src)
    notify(src, 'Bico encerrado. Seu emprego principal não foi alterado.', 'success')
end)

AddEventHandler('playerDropped', function()
    clearSideJob(source)
end)

AddEventHandler('QBCore:Server:OnPlayerUnload', function(src)
    clearSideJob(src or source)
end)

lib.callback.register('domani_sidejobs:server:getState', function(source)
    return {
        sideJob = getSideJobState(source),
        jobs = DomaniSideJobs.Jobs,
    }
end)
