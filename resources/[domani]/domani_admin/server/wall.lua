local Helpers = require 'server.helpers'
local Permissions = require 'server.permissions'
local Logs = require 'server.logs'
local Security = require 'server.security'
local Streamer = require 'server.streamer'
local StreamerConfig = require 'config.streamer'
local WallConfig = require 'config.wall'
local PlayerInfo = require 'server.player_info'

local wallStates = {}
local cityTimeCache = {}

local function formatCityTime(seconds)
    seconds = math.max(0, math.floor(tonumber(seconds) or 0))
    local hours = math.floor(seconds / 3600)
    local minutes = math.floor((seconds % 3600) / 60)

    if hours > 0 then
        return ('%dh %02dm'):format(hours, minutes)
    end
    return ('%dm'):format(minutes)
end

local function getCityHours(citizenid)
    citizenid = tostring(citizenid or '')
    if citizenid == '' or citizenid == '-' then
        return '0h'
    end

    local now = os.time()
    local cache = cityTimeCache[citizenid]
    local cacheSeconds = WallConfig.cityHoursCacheSeconds or 60

    if cache and (now - cache.updated) <= cacheSeconds then
        return formatCityTime(cache.seconds + (now - cache.updated))
    end

    local seconds = PlayerInfo.GetLoginTotalSeconds(citizenid)
    cityTimeCache[citizenid] = {
        seconds = seconds,
        updated = now,
    }

    return formatCityTime(seconds)
end

local function buildWallPayload()
    local payload = {}

    for _, playerId in ipairs(GetPlayers()) do
        local src = tonumber(playerId)
        local level, _, label = Permissions.GetStaffRankLevel(src)
        local jobLabel, jobName, jobGrade = Helpers.getJobLabel(src)
        local player = Helpers.getPlayer(src)
        local gang = player and player.PlayerData.gang or {}
        local citizenid = Helpers.getCitizenId(src) or '-'

        payload[tostring(src)] = {
            source = src,
            id = citizenid,
            citizenid = citizenid,
            name = Helpers.getCharName(src),
            jobName = jobName,
            jobLabel = jobLabel,
            jobRank = jobGrade,
            gangLabel = gang.label or gang.name or '-',
            staffLabel = level > 0 and label or nil,
            staffActive = player and level > 0 and player.PlayerData.metadata.optin == true or false,
            wallActive = wallStates[src] == true,
            streamerLive = Streamer.IsLive(src),
            streamerLabel = StreamerConfig.liveLabel,
            cityHours = getCityHours(citizenid),
        }
    end

    return payload
end

local function pushWallPayload(target)
    local payload = buildWallPayload()
    if target then
        TriggerClientEvent('domani_admin:client:updateWallPlayers', target, payload)
        return
    end

    for src, active in pairs(wallStates) do
        if active then
            TriggerClientEvent('domani_admin:client:updateWallPlayers', src, payload)
        end
    end
end

RegisterNetEvent('domani_admin:server:setWallState', function(state)
    local src = source
    if not Security.guardEvent(src, 'wallState', 1) then return end

    state = state == true
    if state and not Permissions.IsStaffOptin(src) then
        Security.logExploit(src, 'wall ativado sem modostaff')
        return
    end

    if state and not Permissions.IsStaffMember(src) then
        Security.logExploit(src, 'wall ativado sem cargo staff')
        return
    end

    wallStates[src] = state

    if state then
        Logs.Action('wall', 'Wall ativado', src, nil, 'Wall ligado')
        pushWallPayload(src)
    else
        Logs.Action('wall', 'Wall desativado', src, nil, 'Wall desligado')
    end
end)

AddEventHandler('playerDropped', function()
    wallStates[source] = nil
end)

CreateThread(function()
    while true do
        pushWallPayload()
        Wait(WallConfig.refreshMs or 1500)
    end
end)

return {
    buildWallPayload = buildWallPayload,
    pushWallPayload = pushWallPayload,
}
