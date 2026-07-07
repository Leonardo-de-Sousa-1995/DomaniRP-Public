local Permissions = require 'server.permissions'

local function buildPlayerList()
    local players = {}
    for src, player in pairs(exports.qbx_core:GetQBPlayers()) do
        local charinfo = player.PlayerData.charinfo or {}
        local first = charinfo.firstname or ''
        local last = charinfo.lastname or ''
        local charName = ('%s %s'):format(first, last):gsub('^%s+', ''):gsub('%s+$', '')
        if charName == '' then charName = GetPlayerName(src) or ('ID %s'):format(src) end

        players[#players + 1] = {
            id = src,
            name = ('%s | (%s)'):format(charName, GetPlayerName(src) or src),
        }
    end

    table.sort(players, function(a, b) return a.id < b.id end)
    return players
end

local function registerGetPlayersCallback(name)
    lib.callback.register(name, function(source)
        if not Permissions.IsStaffMember(source) or not Permissions.IsStaffOptin(source) then
            return {}
        end
        return buildPlayerList()
    end)
end

registerGetPlayersCallback('domani_admin:server:getPlayers')
registerGetPlayersCallback('qbx_admin:server:getPlayers')
