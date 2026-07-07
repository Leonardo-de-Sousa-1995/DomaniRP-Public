local Config = require 'config.job_lifecycle'
local Helpers = require 'server.helpers'

local STARTER_JOB = Config.starterJob or 'unemployed'
local WELFARE_JOB = Config.welfareJob or 'desempregado'
local STARTER_SECONDS = (Config.starterHoursLimit or 10) * 3600
local CHECK_INTERVAL = (Config.checkIntervalSeconds or 300) * 1000

local function getCitySeconds(srcOrCitizenid)
    if GetResourceState('domani_staffpanel') == 'started' then
        local ok, seconds = pcall(function()
            return exports.domani_staffpanel:GetCitySeconds(srcOrCitizenid)
        end)
        if ok and type(seconds) == 'number' then
            return seconds
        end
    end

    local citizenid = srcOrCitizenid
    local src = tonumber(srcOrCitizenid)
    if src then
        citizenid = Helpers.getCitizenId(src)
    end

    if not citizenid or citizenid == '' then return 0 end

    local row = MySQL.single.await('SELECT total_seconds FROM qbx_dashboard_player_sessions WHERE citizenid = ?', { citizenid })
    return row and tonumber(row.total_seconds) or 0
end

local function isStarterJob(jobName)
    return tostring(jobName or ''):lower() == STARTER_JOB
end

local function graduateStarter(source)
    source = tonumber(source)
    if not source then return end

    local player = exports.qbx_core:GetPlayer(source)
    if not player or not isStarterJob(player.PlayerData.job.name) then return end

    local seconds = getCitySeconds(source)
    if seconds < STARTER_SECONDS then return end

    local success = exports.qbx_core:SetJob(source, WELFARE_JOB, 0)
    if not success then return end

    Helpers.notify(source, 'Voce completou 10 horas na cidade. Seu status foi atualizado para Bolsa Familia.', 'inform')
end

AddEventHandler('QBCore:Server:PlayerLoaded', function(player)
    local src = player and player.PlayerData and player.PlayerData.source
    if src then
        SetTimeout(5000, function()
            graduateStarter(src)
        end)
    end
end)

CreateThread(function()
    while true do
        Wait(CHECK_INTERVAL)

        for _, playerId in ipairs(GetPlayers()) do
            graduateStarter(tonumber(playerId))
        end
    end
end)

return {
    getCitySeconds = getCitySeconds,
    graduateStarter = graduateStarter,
}
