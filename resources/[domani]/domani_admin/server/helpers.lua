local Helpers = {}

local function trim(value)
    return tostring(value or ''):gsub('^%s+', ''):gsub('%s+$', '')
end

function Helpers.notify(source, description, ntype)
    if not source or source <= 0 then return end
    exports.qbx_core:Notify(source, description, ntype or 'inform')
end

function Helpers.getPlayer(source)
    return exports.qbx_core:GetPlayer(source)
end

function Helpers.getCitizenId(source)
    local player = Helpers.getPlayer(source)
    return player and player.PlayerData.citizenid or nil
end

function Helpers.getCharName(source)
    local player = Helpers.getPlayer(source)
    if not player then return GetPlayerName(source) or ('ID %s'):format(source) end
    local charinfo = player.PlayerData.charinfo or {}
    local name = trim(('%s %s'):format(charinfo.firstname or '', charinfo.lastname or ''))
    if name ~= '' then return name end
    return GetPlayerName(source) or ('ID %s'):format(source)
end

function Helpers.getDiscord(source)
    for _, id in ipairs(GetPlayerIdentifiers(source --[[@as string]]) or {}) do
        if id:sub(1, 8) == 'discord:' then return id:sub(9) end
    end
    return '-'
end

function Helpers.isOnline(source)
    source = tonumber(source)
    return source and source > 0 and GetPlayerPing(source) > 0
end

--- Resolve jogador online a partir de source, CitizenID, license/discord ou "me".
---@param defaultSource number|nil fallback quando arg vazio (ex.: proprio staff)
---@param arg string|number|nil
---@return number? target
---@return string? err
function Helpers.resolveOnlineTarget(defaultSource, arg)
    if arg == nil or arg == '' then
        return defaultSource
    end

    local text = tostring(arg):gsub('^%s+', ''):gsub('%s+$', '')
    if text == '' or text:lower() == 'me' then
        return defaultSource
    end

    local asNum = tonumber(text)

    if asNum and Helpers.isOnline(asNum) then
        return asNum
    end

    for _, playerId in ipairs(GetPlayers()) do
        local src = tonumber(playerId)
        if src and Helpers.isOnline(src) then
            local citizenid = Helpers.getCitizenId(src)
            if citizenid and citizenid == text then
                return src
            end
            if asNum and citizenid and tonumber(citizenid) == asNum then
                return src
            end
        end
    end

    local needle = text:lower()
    for _, playerId in ipairs(GetPlayers()) do
        local src = tonumber(playerId)
        if not src or not Helpers.isOnline(src) then goto continue end

        for _, identifier in ipairs(GetPlayerIdentifiers(src --[[@as string]]) or {}) do
            if identifier:lower() == needle or identifier:lower():find(needle, 1, true) then
                return src
            end
        end

        ::continue::
    end

    return nil, 'Jogador offline ou ID invalido. Use ID do servidor (/id), CitizenID ou me.'
end

function Helpers.getJobLabel(source)
    local player = Helpers.getPlayer(source)
    if not player then return 'Desempregado', 'unemployed', '-' end
    local job = player.PlayerData.job or {}
    return job.label or job.name or 'Desempregado', job.name or 'unemployed', job.grade and job.grade.name or tostring(job.grade and job.grade.level or 0)
end

return Helpers
