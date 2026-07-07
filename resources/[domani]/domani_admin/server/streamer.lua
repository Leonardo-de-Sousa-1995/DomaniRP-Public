local Helpers = require 'server.helpers'
local Permissions = require 'server.permissions'
local Logs = require 'server.logs'
local PermConfig = require 'config.permissions'
local StreamerConfig = require 'config.streamer'

local Streamer = {}
local liveStates = {}

function Streamer.HasRole(source)
    source = tonumber(source)
    if not source then return false end
    return IsPlayerAceAllowed(source --[[@as string]], 'streamer')
end

function Streamer.IsLive(source)
    source = tonumber(source)
    if not source then return false end
    return liveStates[source] == true
end

function Streamer.IsProtected(target)
    return Streamer.IsLive(target)
end

function Streamer.BlockIfProtected(staff, target)
    staff = tonumber(staff)
    target = tonumber(target)
    if not target or not Streamer.IsProtected(target) then
        return false
    end

    if staff then
        Helpers.notify(staff, StreamerConfig.blockMessage, 'error')
    end
    return true
end

local function setLiveState(source, active)
    source = tonumber(source)
    if not source then return end

    if active then
        liveStates[source] = true
    else
        liveStates[source] = nil
    end

    local player = Player(source)
    if player and player.state then
        player.state:set('streamerLive', active == true, true)
    end
end

function Streamer.ForceOff(source)
    source = tonumber(source)
    if not source or not Streamer.IsLive(source) then return end
    setLiveState(source, false)
end

function Streamer.ToggleLive(source)
    source = tonumber(source)
    if not source then return false end

    if not Streamer.HasRole(source) then
        Helpers.notify(source, 'Você não possui o cargo Streamer.', 'error')
        return false
    end

    local activating = not Streamer.IsLive(source)
    setLiveState(source, activating)

    if activating then
        Helpers.notify(source, 'Modo Streamer em Live ATIVADO. Você está protegido contra ações staff (exceto ban).', 'success')
        Logs.Action('streamer', 'Streamer em live', source, nil, 'Modo streamer ativado', {
            ['Status'] = 'Ativo',
        })
    else
        Helpers.notify(source, 'Modo Streamer em Live DESATIVADO.', 'inform')
        Logs.Action('streamer', 'Streamer offline', source, nil, 'Modo streamer desativado', {
            ['Status'] = 'Inativo',
        })
    end

    return activating
end

function Streamer.Assign(actor, targetArg)
    actor = tonumber(actor)
    local targetId, err = Helpers.resolveOnlineTarget(nil, targetArg)
    targetId = targetId and math.floor(targetId) or 0

    if not Permissions.RequireStaff(actor, PermConfig.commands.setstreamer) then
        return false, 'Sem permissão.'
    end
    if targetId <= 0 then return false, err or 'ID inválido.' end
    if actor == targetId then return false, 'Você não pode definir o próprio cargo Streamer por aqui.' end
    if not Helpers.isOnline(targetId) then return false, 'Jogador offline.' end
    if Streamer.HasRole(targetId) then return false, 'Este jogador já possui o cargo Streamer.' end

    if not Permissions.SetStreamerRole(targetId) then
        return false, 'Falha ao definir cargo Streamer.'
    end

    Helpers.notify(actor, ('Cargo Streamer definido para %s.'):format(Helpers.getCharName(targetId)), 'success')
    Helpers.notify(targetId, 'Você recebeu o cargo Streamer. Use /streamer para ativar o modo em live.', 'inform')
    Logs.Action('setstreamer', 'Set streamer', actor, targetId, 'Cargo streamer adicionado')
    return true
end

function Streamer.Remove(actor, targetArg)
    actor = tonumber(actor)
    local targetId, err = Helpers.resolveOnlineTarget(nil, targetArg)
    targetId = targetId and math.floor(targetId) or 0

    if not Permissions.RequireStaff(actor, PermConfig.commands.remstreamer) then
        return false, 'Sem permissão.'
    end
    if targetId <= 0 then return false, err or 'ID inválido.' end
    if actor == targetId then return false, 'Você não pode remover o próprio cargo Streamer por aqui.' end
    if not Helpers.isOnline(targetId) then return false, 'Jogador offline.' end
    if not Streamer.HasRole(targetId) then return false, 'Este jogador não possui o cargo Streamer.' end

    Streamer.ForceOff(targetId)
    Permissions.RemoveStreamerRole(targetId)

    Helpers.notify(actor, ('Cargo Streamer removido de %s.'):format(Helpers.getCharName(targetId)), 'success')
    Helpers.notify(targetId, 'Seu cargo Streamer foi removido.', 'error')
    Logs.Action('remstreamer', 'Remove streamer', actor, targetId, 'Cargo streamer removido')
    return true
end

AddEventHandler('playerDropped', function()
    liveStates[source] = nil
end)

AddEventHandler('QBCore:Server:PlayerLoaded', function(player)
    if not player or player.Offline then return end
    Streamer.ForceOff(player.PlayerData.source)
end)

exports('IsStreamerLiveProtected', Streamer.IsProtected)
exports('HasStreamerRole', Streamer.HasRole)

return Streamer
