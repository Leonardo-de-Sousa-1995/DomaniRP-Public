local Guards = {}
local GuardConfig = require 'config.guards'

local eventCooldowns = {}
local dvPending = {}

function Guards.clampDvAreaRadius(radius)
    radius = tonumber(radius) or 0
    if radius <= 0 then return GuardConfig.maxDvSingleRadius end
    return math.min(radius, GuardConfig.maxDvAreaRadius)
end

function Guards.clampGodRadius(radius)
    radius = tonumber(radius) or 0
    if radius <= 0 then return 5.0 end
    return math.min(radius, GuardConfig.maxGodAreaRadius)
end

function Guards.clampItemAmount(amount, source)
    amount = math.floor(tonumber(amount) or 0)
    if amount <= 0 then return 0 end

    if source then
        local Permissions = require 'server.permissions'
        if Permissions.GetStaffRankKey(source) == 'ceo' then
            return amount
        end
    end

    return math.min(amount, GuardConfig.maxItemAmount)
end

function Guards.clampMoney(amount)
    amount = math.floor(tonumber(amount) or 0)
    if amount <= 0 then return 0 end
    return math.min(amount, GuardConfig.maxMoneyAmount)
end

function Guards.requireReason(reason, minLen)
    reason = tostring(reason or ''):gsub('^%s+', ''):gsub('%s+$', '')
    minLen = minLen or GuardConfig.minBanReasonLength
    return #reason >= minLen, reason
end

---@return boolean allowed
function Guards.checkEventCooldown(source, key)
    source = tonumber(source)
    key = tostring(key or '')
    if not source or key == '' then return false end

    local limits = GuardConfig.eventCooldownSeconds or {}
    local seconds = tonumber(limits[key]) or 2
    local now = os.time()

    eventCooldowns[source] = eventCooldowns[source] or {}
    local last = eventCooldowns[source][key]
    if last and (now - last) < seconds then
        local Security = require 'server.security'
        Security.logExploit(source, ('Cooldown staff: %s'):format(key))
        return false
    end

    eventCooldowns[source][key] = now
    return true
end

function Guards.markDvPending(source, mode, radius)
    source = tonumber(source)
    if not source then return end

    dvPending[source] = {
        mode = mode == 'area' and 'area' or 'single',
        radius = tonumber(radius) or GuardConfig.maxDvSingleRadius,
        expires = os.time() + (GuardConfig.dvPendingTimeoutSeconds or 15),
    }
end

---@return boolean valid
function Guards.consumeDvPending(source, mode, radius)
    source = tonumber(source)
    if not source then return false end

    local pending = dvPending[source]
    dvPending[source] = nil
    if not pending then return false end
    if os.time() > (pending.expires or 0) then return false end

    mode = mode == 'area' and 'area' or 'single'
    if pending.mode ~= mode then return false end

    if mode == 'area' then
        local expected = Guards.clampDvAreaRadius(pending.radius)
        local got = Guards.clampDvAreaRadius(radius)
        if math.abs(expected - got) > 0.01 then return false end
    end

    return true
end

function Guards.clearPlayerState(source)
    source = tonumber(source)
    if not source then return end
    eventCooldowns[source] = nil
    dvPending[source] = nil
end

AddEventHandler('playerDropped', function()
    Guards.clearPlayerState(source)
end)

return Guards
