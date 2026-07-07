local playerSessions = {}

local function formatDuration(seconds)
    seconds = math.max(0, math.floor(tonumber(seconds) or 0))
    local h = math.floor(seconds / 3600)
    local m = math.floor((seconds % 3600) / 60)
    if h > 0 then
        return ('%02d:%02d'):format(h, m)
    end
    return ('%02dm'):format(m)
end

local function getDirtyMoney(source)
    local item = Config.DirtyMoneyItem or 'black_money'
    if GetResourceState('ox_inventory') == 'started' then
        local ok, result = pcall(function()
            return exports.ox_inventory:Search(source, 'count', item)
        end)
        if ok and result then
            if type(result) == 'number' then
                return result
            end
            if type(result) == 'table' then
                return tonumber(result[item]) or 0
            end
        end
    end
    return 0
end

AddEventHandler('playerJoining', function()
    local src = source
    playerSessions[src] = os.time()
end)

AddEventHandler('playerDropped', function()
    playerSessions[source] = nil
end)

AddEventHandler('onResourceStart', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    for _, playerId in ipairs(GetPlayers()) do
        local src = tonumber(playerId)
        if src and not playerSessions[src] then
            playerSessions[src] = os.time()
        end
    end
end)

lib.callback.register('domani_pausemenu:server:getData', function(source)
    local joinedAt = playerSessions[source] or os.time()
    local onlineSeconds = os.time() - joinedAt

    return {
        dirty = getDirtyMoney(source),
        ping = GetPlayerPing(source) or 0,
        onlineTime = formatDuration(onlineSeconds),
        online = {
            current = #GetPlayers(),
            max = GetConvarInt('sv_maxclients', 48),
        },
    }
end)

RegisterNetEvent('domani_pausemenu:server:disconnect', function()
    local src = source
    DropPlayer(src, 'Você desconectou do servidor.')
end)

exports('GetOnlineCount', function()
    return #GetPlayers()
end)
