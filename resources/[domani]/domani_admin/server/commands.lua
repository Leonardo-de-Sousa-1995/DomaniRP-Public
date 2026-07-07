--[[
    domani_admin — todos os comandos staff em um unico arquivo.
    Permissoes por cargo: config/permissions.lua
    Requisito padrao: /modostaff ativo (config/guards.lua)
]]

local Helpers = require 'server.helpers'
local Permissions = require 'server.permissions'
local Logs = require 'server.logs'
local Guards = require 'server.guards'
local PermConfig = require 'config.permissions'
local GuardConfig = require 'config.guards'
local PlayerInfo = require 'server.player_info'
local Streamer = require 'server.streamer'
local Security = require 'server.security'
local Punishments = require 'server.punishments'

local frozen = {}

local function blockStreamerLive(staff, target)
    return Streamer.BlockIfProtected(staff, target)
end

local function ignoreMovementFor(...)
    if GetResourceState('domani_anticheat') ~= 'started' then return end
    local seconds = 30
    for i = 1, select('#', ...) do
        local id = select(i, ...)
        if id then
            exports.domani_anticheat:IgnoreMovementForPlayer(id, seconds)
        end
    end
end

--- Registra comando staff: permissao so via Permissions.RequireStaff (sem restricted do ox_lib).
local function staffCmd(name, def, handler, permKey)
    permKey = permKey or name
    local required = PermConfig.commands[permKey] or 'ceo'

    lib.addCommand(name, def, function(source, args, raw)
        if not Permissions.RequireStaff(source, required) then return end
        handler(source, args, raw)
    end)
end

local TARGET_HELP = 'ID do servidor, CitizenID ou me'

---@param source number
---@param arg string|number|nil
---@param optional boolean|nil
---@return number|nil
local function targetFrom(source, arg, optional)
    local target, err = Helpers.resolveOnlineTarget(source, arg)
    if target then return target end
    if optional and (arg == nil or arg == '') then
        return source
    end
    Helpers.notify(source, err or 'Jogador offline ou ID invalido.', 'error')
    return nil
end

-- =============================================================================
-- /id - Mostra seu ID no servidor e CitizenID
-- =============================================================================

lib.addCommand('id', {
    help = 'Mostra seu ID no servidor',
}, function(source)
    Helpers.notify(source, ('Source: %s | CitizenID: %s — use qualquer um nos comandos staff.'):format(source, Helpers.getCitizenId(source) or '-'), 'inform')
end)

lib.addCommand('cargo', {
    help = 'Mostra seu cargo staff (ACE)',
}, function(source)
    local level, rank, label = Permissions.GetStaffRankLevel(source)
    if level == 0 then
        Helpers.notify(source, 'Voce nao possui cargo staff no ACE.', 'error')
        return
    end
    local optin = Permissions.IsStaffOptin(source) and 'ativo' or 'inativo'
    Helpers.notify(source, ('Cargo: %s (%s) | Modo staff: %s — use /modostaff'):format(label, rank, optin), 'inform')
end)

-- =============================================================================
-- /tpto - Teleporta ate um jogador online
-- =============================================================================

staffCmd('tpto', {
    help = 'Teleporta ate um jogador',
    params = { { name = 'id', help = TARGET_HELP } },
}, function(source, args)
    local target = targetFrom(source, args.id)
    if not target then return end
    if blockStreamerLive(source, target) then return end

    local coords = GetEntityCoords(GetPlayerPed(target))
    SetEntityCoords(GetPlayerPed(source), coords.x, coords.y, coords.z, false, false, false, false)
    ignoreMovementFor(source, target)
    Helpers.notify(source, ('Teleportado ate %s.'):format(Helpers.getCharName(target)), 'success')
    Logs.Action('tpto', 'Teleporte ate jogador', source, target, 'TP ate jogador')
end)

-- =============================================================================
-- /tptome - Puxa um jogador ate a sua posicao
-- =============================================================================

staffCmd('tptome', {
    help = 'Puxa um jogador ate voce',
    params = { { name = 'id', help = TARGET_HELP } },
}, function(source, args)
    local target = targetFrom(source, args.id)
    if not target then return end
    if not Permissions.RequireStaffOnTarget(source, target) then return end
    if blockStreamerLive(source, target) then return end

    local coords = GetEntityCoords(GetPlayerPed(source))
    SetEntityCoords(GetPlayerPed(target), coords.x, coords.y, coords.z, false, false, false, false)
    ignoreMovementFor(source, target)
    Helpers.notify(source, ('Voce puxou %s.'):format(Helpers.getCharName(target)), 'success')
    Helpers.notify(target, ('Voce foi puxado por %s.'):format(Helpers.getCharName(source)), 'inform')
    Logs.Action('tptome', 'Puxou jogador', source, target, 'TP ate staff')
end)

-- =============================================================================
-- /tpway - Teleporta ate o marcador do mapa (waypoint)
-- =============================================================================

staffCmd('tpway', {
    help = 'Teleporta ate o marcador do mapa',
}, function(source)
    TriggerClientEvent('QBCore:Command:GoToMarker', source)
    ignoreMovementFor(source)
    Logs.Action('tpway', 'Teleporte waypoint', source, nil, 'TP marcador')
end)

-- =============================================================================
-- /tp - Teleporta ate jogador (ID) ou coordenadas x y z
-- =============================================================================

staffCmd('tp', {
    help = 'Teleporta ate jogador (ID) ou coordenadas x y z',
    params = {
        { name = 'x', help = 'ID/CitizenID ou coordenada X' },
        { name = 'y', type = 'number', help = 'Coordenada Y', optional = true },
        { name = 'z', type = 'number', help = 'Coordenada Z', optional = true },
    },
}, function(source, args)
    if args.y and args.z then
        local x = tonumber(args.x)
        local y, z = args.y + 0.0, args.z + 0.0
        if x and x ~= 0 and y ~= 0 and z ~= 0 then
            TriggerClientEvent('QBCore:Command:TeleportToCoords', source, x, y, z)
            ignoreMovementFor(source)
            Logs.Action('tp', 'Teleporte coordenadas', source, nil, ('TP %.1f %.1f %.1f'):format(x, y, z))
        else
            Helpers.notify(source, 'Coordenadas invalidas.', 'error')
        end
        return
    end

    local target = targetFrom(source, args.x)
    if not target then return end
    if blockStreamerLive(source, target) then return end

    local coords = GetEntityCoords(GetPlayerPed(target))
    SetEntityCoords(GetPlayerPed(source), coords.x, coords.y, coords.z, false, false, false, false)
    ignoreMovementFor(source, target)
    Helpers.notify(source, ('Teleportado ate %s.'):format(Helpers.getCharName(target)), 'success')
    Logs.Action('tp', 'Teleporte ate jogador', source, target, 'TP ate jogador')
end)

-- =============================================================================
-- /nc - Ativa ou desativa noclip
-- =============================================================================

staffCmd('nc', {
    help = 'Ativa/desativa noclip',
}, function(source)
    TriggerClientEvent('domani_admin:client:ToggleNoClip', source)
    ignoreMovementFor(source)
    Logs.Action('nc', 'Noclip alternado', source, nil, 'Toggle noclip')
end)

-- =============================================================================
-- /noclip - Alias de /nc, ativa ou desativa noclip
-- =============================================================================

staffCmd('noclip', {
    help = 'Ativa/desativa noclip',
}, function(source, args, raw)
    TriggerClientEvent('domani_admin:client:ToggleNoClip', source)
    ignoreMovementFor(source)
    Logs.Action('noclip', 'Noclip alternado', source, nil, 'Toggle noclip')
end, 'noclip')

-- =============================================================================
-- /wall - Ativa ou desativa wall administrativo (info de jogadores)
-- =============================================================================

staffCmd('wall', {
    help = 'Ativa/desativa wall administrativo',
}, function(source)
    TriggerClientEvent('domani_admin:client:toggleWall', source)
end)

-- =============================================================================
-- /blips - Ativa ou desativa blips de jogadores no mapa
-- =============================================================================

staffCmd('blips', {
    help = 'Ativa/desativa blips de jogadores no mapa',
}, function(source)
    TriggerClientEvent('domani_admin:client:blips', source)
    Logs.Action('wall', 'Blips alternados', source, nil, 'Toggle blips')
end)

-- =============================================================================
-- /names - Ativa ou desativa nomes acima dos jogadores
-- =============================================================================

staffCmd('names', {
    help = 'Ativa/desativa nomes de jogadores',
}, function(source)
    TriggerClientEvent('domani_admin:client:names', source)
end)

-- =============================================================================
-- /revive - Revive um jogador (ou a si mesmo se nao passar ID)
-- =============================================================================

staffCmd('revive', {
    help = 'Revive um jogador',
    params = {
        { name = 'id', help = TARGET_HELP, optional = true },
    },
}, function(source, args)
    local target = targetFrom(source, args.id, true)
    if not target then return end
    if target ~= source and not Permissions.RequireStaffOnTarget(source, target) then return end

    TriggerClientEvent('qbx_medical:client:playerRevived', target)
    Helpers.notify(source, ('%s foi revivido.'):format(Helpers.getCharName(target)), 'success')
    if target ~= source then
        Helpers.notify(target, 'Voce foi revivido pela staff.', 'inform')
    end
    Logs.Action('revive', 'Revive', source, target ~= source and target or nil, 'Revive aplicado')
    if GetResourceState('domani_anticheat') == 'started' then
        exports.domani_anticheat:AuditStaffAction(source, 'revive', 'Revive', target, {}, true)
        exports.domani_anticheat:MarkAdminAction(target, 'revive', 30)
    end
end)

-- =============================================================================
-- /god - Restaura vida e colete do jogador (ou de si mesmo)
-- =============================================================================

staffCmd('god', {
    help = 'Cura/restaura vida do jogador',
    params = {
        { name = 'id', help = TARGET_HELP, optional = true },
    },
}, function(source, args)
    local target = targetFrom(source, args.id, true)
    if not target then return end
    if target ~= source and not Permissions.RequireStaffOnTarget(source, target) then return end

    TriggerClientEvent('domani_admin:client:applyGod', target)
    Helpers.notify(source, ('God aplicado em %s.'):format(Helpers.getCharName(target)), 'success')
    Logs.Action('god', 'God', source, target ~= source and target or nil, 'God aplicado')
end)

-- =============================================================================
-- /godarea - Aplica god em todos os jogadores dentro de um raio (max 50m)
-- =============================================================================

staffCmd('godarea', {
    help = 'God em area (raio limitado)',
    params = {
        { name = 'raio', type = 'number', help = 'Raio em metros (max 50)', optional = true },
    },
}, function(source, args)
    local radius = Guards.clampGodRadius(args.raio or 10)
    local srcPed = GetPlayerPed(source)
    local srcCoords = GetEntityCoords(srcPed)
    local total = 0

    for _, playerId in ipairs(GetPlayers()) do
        local target = tonumber(playerId)
        local ped = GetPlayerPed(target)
        local coords = GetEntityCoords(ped)
        if #(coords - srcCoords) <= radius then
            TriggerClientEvent('domani_admin:client:applyGod', target)
            total = total + 1
        end
    end

    Helpers.notify(source, ('God area: %s jogador(es) em %sm.'):format(total, radius), 'success')
    Logs.Action('godarea', 'God em area', source, nil, 'God area', { ['Raio'] = radius .. 'm', ['Afetados'] = total })
end)

-- =============================================================================
-- /freeze - Congela ou descongela um jogador
-- =============================================================================

staffCmd('freeze', {
    help = 'Congela/descongela um jogador',
    params = { { name = 'id', help = TARGET_HELP } },
}, function(source, args)
    local target = targetFrom(source, args.id)
    if not target then return end
    if not Permissions.RequireStaffOnTarget(source, target) then return end

    frozen[target] = not frozen[target]
    FreezeEntityPosition(GetPlayerPed(target), frozen[target] == true)
    Helpers.notify(source, frozen[target] and 'Jogador congelado.' or 'Jogador descongelado.', 'success')
    Logs.Action('freeze', 'Freeze', source, target, frozen[target] and 'Congelou jogador' or 'Descongelou jogador')
end)

-- =============================================================================
-- /uncuff - Remove algemas (voce ou ID do jogador alvo)
-- =============================================================================

local Uncuff = require 'server.uncuff'

staffCmd('uncuff', {
    help = 'Remove algemas (voce ou ID do jogador)',
    params = {
        { name = 'id', help = TARGET_HELP .. ' (opcional)', optional = true },
    },
}, function(source, args)
    local target = targetFrom(source, args.id, true)
    if not target then return end
    local ok, err = Uncuff.Apply(source, target)
    if not ok then
        Helpers.notify(source, err or 'Falha ao desalgemar.', 'error')
    end
end)

-- =============================================================================
-- /kill - Mata um jogador
-- =============================================================================

staffCmd('kill', {
    help = 'Mata um jogador',
    params = { { name = 'id', help = TARGET_HELP } },
}, function(source, args)
    local target = targetFrom(source, args.id)
    if not target then return end
    if not Permissions.RequireStaffOnTarget(source, target) then return end
    if blockStreamerLive(source, target) then return end

    TriggerClientEvent('domani_admin:client:kill', target)
    Helpers.notify(source, ('%s foi morto.'):format(Helpers.getCharName(target)), 'success')
    Logs.Action('kill', 'Kill', source, target, 'Kill aplicado')
end)

AddEventHandler('playerDropped', function()
    frozen[source] = nil
end)

-- =============================================================================
-- /dv - Deleta 1 veiculo (Pleno+)
-- =============================================================================

local function runDvSingle(source)
    Guards.markDvPending(source, 'single', GuardConfig.maxDvSingleRadius)
    TriggerClientEvent('domani_admin:client:deleteVehicle', source)
end

local function runDvArea(source, radius)
    radius = Guards.clampDvAreaRadius(radius)
    Guards.markDvPending(source, 'area', radius)
    TriggerClientEvent('domani_admin:client:deleteVehicleArea', source, radius)
end

staffCmd('dv', {
    help = 'Deleta 1 veiculo (atual ou o mais proximo em 10m)',
}, function(source)
    if not Guards.checkEventCooldown(source, 'dv') then return end
    runDvSingle(source)
end)

-- =============================================================================
-- /dvarea [raio] - Deleta todos os veiculos no raio (Senior+, max 100m)
-- =============================================================================

staffCmd('dvarea', {
    help = 'Deleta todos os veiculos no raio informado (max 100m)',
    params = {
        { name = 'raio', type = 'number', help = 'Raio em metros' },
    },
}, function(source, args)
    if not Guards.checkEventCooldown(source, 'dvarea') then return end
    runDvArea(source, Guards.clampDvAreaRadius(args.raio))
end)

RegisterNetEvent('domani_admin:server:requestDvSingle', function()
    local src = source
    if not Permissions.RequireStaff(src, PermConfig.commands.dv) then
        Security.logExploit(src, 'requestDvSingle sem permissao')
        return
    end
    if not Guards.checkEventCooldown(src, 'dv') then return end
    runDvSingle(src)
end)

RegisterNetEvent('domani_admin:server:requestDvArea', function(radius)
    local src = source
    if not Permissions.RequireStaff(src, PermConfig.commands.dvarea) then
        Security.logExploit(src, 'requestDvArea sem permissao')
        return
    end
    if not Guards.checkEventCooldown(src, 'dvarea') then return end
    runDvArea(src, Guards.clampDvAreaRadius(radius))
end)

RegisterNetEvent('domani_admin:server:dvResult', function(mode, radius, deleted)
    local src = source
    if not Permissions.IsStaffOptin(src) then
        Security.logExploit(src, 'dvResult sem modostaff')
        return
    end
    if not Guards.consumeDvPending(src, mode, radius) then
        Security.logExploit(src, 'dvResult sem pending valido', { mode = mode, radius = radius })
        return
    end
    if not Guards.checkEventCooldown(src, 'dvResult') then return end

    deleted = math.floor(tonumber(deleted) or 0)
    if deleted < 0 then deleted = 0 end
    if deleted > 500 then deleted = 500 end

    local modeLabel = mode == 'area' and 'DV Area' or 'DV'
    Logs.Action('dv', modeLabel, src, nil, 'Veiculos removidos', {
        ['Modo'] = mode == 'area' and ('Raio ' .. (radius or 0) .. 'm') or '1 veiculo (10m)',
        ['Quantidade'] = deleted or 0,
    })
    if (deleted or 0) == 0 then
        Helpers.notify(src, 'Nenhum veiculo encontrado para remover.', 'error')
    else
        Helpers.notify(src, ('%s veiculo(s) removido(s).'):format(deleted), 'success')
    end
end)

-- =============================================================================
-- /fix - Repara o veiculo em que o staff esta
-- =============================================================================

staffCmd('fix', {
    help = 'Repara o veiculo atual',
}, function(source)
    TriggerClientEvent('domani_admin:client:fixVehicle', source)
    Logs.Action('fix', 'Fix veiculo', source, nil, 'Veiculo reparado')
end)

-- =============================================================================
-- /tuning - Max tune no veiculo atual (Senior+, motorista, /modostaff)
-- =============================================================================

staffCmd('tuning', {
    help = 'Aplica tuning maximo no veiculo atual (Senior+)',
}, function(source)
    if not Security.guardEvent(source, 'tuning', 8) then return end

    local ped = GetPlayerPed(source)
    local vehicle = GetVehiclePedIsIn(ped, false)
    if not vehicle or vehicle == 0 then
        Helpers.notify(source, 'Entre no banco do motorista para usar /tuning.', 'error')
        return
    end

    if GetPedInVehicleSeat(vehicle, -1) ~= ped then
        Helpers.notify(source, 'Voce precisa estar no banco do motorista.', 'error')
        return
    end

    TriggerClientEvent('domani_admin:client:applyMaxTune', source)
end)

RegisterNetEvent('domani_admin:server:tuningApplied', function(data)
    local src = source
    if not Security.guardEvent(src, 'tuningApplied', 3) then return end
    if not Permissions.RequireStaff(src, PermConfig.commands.tuning) then
        Security.logExploit(src, 'tuningApplied sem permissao')
        return
    end

    data = type(data) == 'table' and data or {}
    Logs.Action('tuning', 'Max tune', src, nil, 'Tuning staff aplicado', {
        ['Modelo'] = data.model or '-',
        ['Placa'] = data.plate or 'Staff',
    })
end)

-- =============================================================================
-- /car - Spawna veiculo temporario (Senior+) — ex: /car panto
-- =============================================================================

local Vehicles = require 'server.vehicles'

local function runStaffCar(source, model)
    if not Guards.checkEventCooldown(source, 'car') then return end

    local ok, spawnedModel, plate, err = Vehicles.SpawnStaffCar(source, model)
    if not ok then
        Vehicles.NotifySpawnError(source, err, spawnedModel)
        return
    end

    Helpers.notify(source, ('Veiculo %s spawnado (%s).'):format(spawnedModel, plate or '-'), 'success')
    Logs.Action('car', 'Spawn veiculo', source, nil, 'Veiculo spawnado (staff)', {
        ['Modelo'] = spawnedModel,
        ['Placa'] = plate or '-',
    })
end

staffCmd('car', {
    help = 'Spawna veiculo temporario (ex: /car panto)',
    params = { { name = 'modelo', type = 'string', help = 'Modelo/spawn name do veiculo' } },
}, function(source, args)
    runStaffCar(source, args.modelo)
end)

RegisterNetEvent('domani_admin:server:requestCar', function(model)
    local src = source
    if not Permissions.RequireStaff(src, PermConfig.commands.car) then
        Security.logExploit(src, 'requestCar sem permissao')
        return
    end
    runStaffCar(src, model)
end)

-- =============================================================================
-- /adv - Abre painel interativo de advertencia Domani (Pleno+)
-- =============================================================================

staffCmd('adv', {
    help = 'Abre painel de advertencia Domani',
}, function(source)
    TriggerClientEvent('domani_admin:client:openAdvMenu', source)
end)

-- =============================================================================
-- /warn - Alias de /adv (painel interativo)
-- =============================================================================

staffCmd('warn', {
    help = 'Alias de /adv (painel interativo)',
}, function(source)
    TriggerClientEvent('domani_admin:client:openAdvMenu', source)
end, 'warn')

-- =============================================================================
-- /unadv - Remove ADV/pena ativa de um jogador (Senior+)
-- =============================================================================

staffCmd('unadv', {
    help = 'Remove ADV/pena ativa de um jogador',
}, function(source)
    TriggerClientEvent('domani_admin:client:openUnadvMenu', source)
end)

-- =============================================================================
-- /kick - Expulsa um jogador do servidor com motivo
-- =============================================================================

staffCmd('kick', {
    help = 'Expulsa um jogador do servidor',
    params = {
        { name = 'id', help = TARGET_HELP },
        { name = 'motivo', type = 'string', help = 'Motivo do kick' },
    },
}, function(source, args)
    local target = targetFrom(source, args.id)
    if not target then return end
    if not Permissions.RequireStaffOnTarget(source, target) then return end
    if blockStreamerLive(source, target) then return end

    local ok, reason = Guards.requireReason(args.motivo, 3)
    if not ok then Helpers.notify(source, 'Informe um motivo para o kick.', 'error') return end

    Logs.Action('kick', 'Kick', source, target, 'Kick aplicado', { ['Motivo'] = reason })
    DropPlayer(target --[[@as string]], ('Kick: %s | Staff: %s'):format(reason, Helpers.getCharName(source)))
end)

-- =============================================================================
-- /ban - Abre painel interativo de banimento Domani (Pleno+)
-- =============================================================================

staffCmd('ban', {
    help = 'Abre painel de banimento Domani',
}, function(source)
    TriggerClientEvent('domani_admin:client:openBanMenu', source)
end)

-- =============================================================================
-- /unban - Remove ban ativo de um jogador online (Senior+)
-- =============================================================================

staffCmd('unban', {
    help = 'Remove ban ativo de um jogador',
}, function(source)
    TriggerClientEvent('domani_admin:client:openUnbanMenu', source)
end)

-- =============================================================================
-- /advs - Lista as ultimas advertencias de um jogador online
-- =============================================================================

staffCmd('advs', {
    help = 'Consulta ADVs de um jogador online',
    params = { { name = 'id', help = TARGET_HELP } },
}, function(source, args)
    local target = targetFrom(source, args.id)
    if not target then return end

    local citizenid = Helpers.getCitizenId(target)
    local rows = Punishments.getRecentAdvs(citizenid, 10)

    if #rows == 0 then
        Helpers.notify(source, 'Nenhuma ADV registrada.', 'inform')
        return
    end

    local lines = {}
    for i = 1, #rows do
        lines[#lines + 1] = ('#%s %s | %s (%smin) | %s'):format(i, rows[i].created_at, rows[i].adv_type or '-', rows[i].minutes or 0, rows[i].observation or rows[i].reason)
    end
    Helpers.notify(source, table.concat(lines, ' | '), 'inform')
end, 'adv')

-- =============================================================================
-- /setstaff - Abre painel para adicionar cargo staff (Senior+)
-- =============================================================================

staffCmd('setstaff', {
    help = 'Abre painel para definir cargo staff de um jogador',
}, function(source)
    TriggerClientEvent('domani_admin:client:openSetStaffMenu', source)
end)

-- =============================================================================
-- /remstaff - Abre painel para remover cargo staff (Senior+)
-- =============================================================================

staffCmd('remstaff', {
    help = 'Abre painel para remover cargo staff de um jogador',
}, function(source)
    TriggerClientEvent('domani_admin:client:openRemStaffMenu', source)
end)

-- =============================================================================
-- /setstreamer - Define cargo Streamer extra (Senior+) — compativel com staff
-- =============================================================================

staffCmd('setstreamer', {
    help = 'Define cargo Streamer de um jogador',
    params = { { name = 'id', help = TARGET_HELP } },
}, function(source, args)
    local target = targetFrom(source, args.id)
    if not target then return end
    local ok, err = Streamer.Assign(source, target)
    if not ok then
        Helpers.notify(source, err or 'Falha ao definir cargo Streamer.', 'error')
    end
end)

-- =============================================================================
-- /remstreamer - Remove cargo Streamer (Senior+)
-- =============================================================================

staffCmd('remstreamer', {
    help = 'Remove cargo Streamer de um jogador',
    params = { { name = 'id', help = TARGET_HELP } },
}, function(source, args)
    local target = targetFrom(source, args.id)
    if not target then return end
    local ok, err = Streamer.Remove(source, target)
    if not ok then
        Helpers.notify(source, err or 'Falha ao remover cargo Streamer.', 'error')
    end
end)

-- =============================================================================
-- /streamer - Ativa/desativa modo em live (cargo Streamer)
-- =============================================================================

lib.addCommand('streamer', {
    help = 'Ativa/desativa modo Streamer em Live',
    restricted = 'group.streamer',
}, function(source)
    Streamer.ToggleLive(source)
end)

-- =============================================================================
-- /addjob - Menu para definir emprego ou gangue de um jogador
-- =============================================================================

staffCmd('addjob', {
    help = 'Abre menu para definir emprego ou gangue de um jogador',
}, function(source)
    TriggerClientEvent('domani_admin:client:openAddJobMenu', source)
end)

-- =============================================================================
-- /setjob - Define o emprego (job) e grade de um jogador
-- =============================================================================

staffCmd('setjob', {
    help = 'Define job de um jogador',
    params = {
        { name = 'id', help = TARGET_HELP },
        { name = 'job', type = 'string', help = 'Nome do job' },
        { name = 'grade', type = 'number', help = 'Grade', optional = true },
    },
}, function(source, args)
    local target = targetFrom(source, args.id)
    if not target then return end
    if not Permissions.RequireStaffOnTarget(source, target) then return end

    local player = Helpers.getPlayer(target)
    if not player then return end

    local grade = tonumber(args.grade) or 0
    player.Functions.SetJob(string.lower(args.job), grade)
    Helpers.notify(source, ('Job %s definido.'):format(args.job), 'success')
    Logs.Action('org', 'Set job', source, target, 'Job alterado', { ['Job'] = args.job, ['Grade'] = grade })
end)

-- =============================================================================
-- /setgang - Define a gang e grade de um jogador
-- =============================================================================

staffCmd('setgang', {
    help = 'Define gang de um jogador',
    params = {
        { name = 'id', help = TARGET_HELP },
        { name = 'gang', type = 'string', help = 'Nome da gang' },
        { name = 'grade', type = 'number', help = 'Grade', optional = true },
    },
}, function(source, args)
    local target = targetFrom(source, args.id)
    if not target then return end
    if not Permissions.RequireStaffOnTarget(source, target) then return end

    local player = Helpers.getPlayer(target)
    if not player then return end

    local grade = tonumber(args.grade) or 0
    player.Functions.SetGang(string.lower(args.gang), grade)
    Helpers.notify(source, ('Gang %s definida.'):format(args.gang), 'success')
    Logs.Action('org', 'Set gang', source, target, 'Gang alterada', { ['Gang'] = args.gang, ['Grade'] = grade })
end)

-- =============================================================================
-- /giveitem - Da um item do ox_inventory para um jogador
-- =============================================================================

staffCmd('giveitem', {
    help = 'Da item a um jogador',
    params = {
        { name = 'id', help = TARGET_HELP },
        { name = 'item', type = 'string', help = 'Nome do item' },
        { name = 'quantidade', type = 'number', help = 'Quantidade', optional = true },
    },
}, function(source, args)
    local target = targetFrom(source, args.id)
    if not target then return end

    local amount = Guards.clampItemAmount(args.quantidade or 1, source)
    if amount <= 0 then Helpers.notify(source, 'Quantidade invalida.', 'error') return end

    local added = exports.ox_inventory:AddItem(target, args.item, amount)
    if not added then Helpers.notify(source, 'Falha ao adicionar item.', 'error') return end

    Helpers.notify(source, ('%sx %s enviado.'):format(amount, args.item), 'success')
    Logs.Action('giveitem', 'Give item', source, target, 'Item entregue', { ['Item'] = args.item, ['Quantidade'] = amount })
end)

-- =============================================================================
-- /viewinv - Abre o inventario de um jogador para inspecao
-- =============================================================================

staffCmd('viewinv', {
    help = 'Abre inventario de um jogador',
    params = { { name = 'id', help = TARGET_HELP } },
}, function(source, args)
    local target = targetFrom(source, args.id)
    if not target then return end

    exports.ox_inventory:forceOpenInventory(source, 'player', target)
    Logs.Action('clearinv', 'View inventory', source, target, 'Inventario aberto')
end)

-- =============================================================================
-- /givemoney - Adiciona dinheiro (cash ou bank) a um jogador
-- =============================================================================

staffCmd('givemoney', {
    help = 'Adiciona dinheiro a um jogador (cash/bank)',
    params = {
        { name = 'id', help = TARGET_HELP },
        { name = 'tipo', type = 'string', help = 'cash ou bank' },
        { name = 'valor', type = 'number', help = 'Valor' },
    },
}, function(source, args)
    local target = targetFrom(source, args.id)
    if not target then return end

    local moneyType = string.lower(args.tipo)
    if moneyType ~= 'cash' and moneyType ~= 'bank' then
        Helpers.notify(source, 'Tipo invalido. Use cash ou bank.', 'error')
        return
    end

    local amount = Guards.clampMoney(args.valor)
    if amount <= 0 then Helpers.notify(source, 'Valor invalido.', 'error') return end

    local authorized = true
    if GetResourceState('domani_anticheat') == 'started' then
        authorized = exports.domani_anticheat:IsGivemoneyAuthorized(source, amount, moneyType)
        if not authorized then
            Helpers.notify(source, 'Valor acima do permitido para seu cargo ou /modostaff inativo.', 'error')
            exports.domani_anticheat:AuditStaffAction(source, 'givemoney', 'Give money negado', target, {
                amount = amount, moneyType = moneyType, authorized = false,
            }, false)
            return
        end
    end

    local player = Helpers.getPlayer(target)
    player.Functions.AddMoney(moneyType, amount, 'domani_admin_givemoney')
    Helpers.notify(source, ('$%s %s adicionado.'):format(amount, moneyType), 'success')
    Logs.Action('givemoney', 'Give money', source, target, 'Dinheiro adicionado', { ['Tipo'] = moneyType, ['Valor'] = amount })
    if GetResourceState('domani_anticheat') == 'started' then
        exports.domani_anticheat:AuditStaffAction(source, 'givemoney', 'Give money', target, {
            amount = amount, moneyType = moneyType,
        }, true)
        exports.domani_anticheat:MarkAdminAction(source, 'givemoney', 30)
    end
end)

-- =============================================================================
-- /clearinv - Limpa todo o inventario de um jogador
-- =============================================================================

staffCmd('clearinv', {
    help = 'Limpa inventario de um jogador',
    params = { { name = 'id', help = TARGET_HELP } },
}, function(source, args)
    local target = targetFrom(source, args.id)
    if not target then return end
    if not Permissions.RequireStaffOnTarget(source, target) then return end

    exports.ox_inventory:ClearInventory(target)
    Helpers.notify(source, ('Inventario de %s limpo.'):format(Helpers.getCharName(target)), 'success')
    Logs.Action('clearinv', 'Clear inventory', source, target, 'Inventario limpo')
end)

-- =============================================================================
-- /setmoney - Define o valor exato de cash ou bank de um jogador
-- =============================================================================

staffCmd('setmoney', {
    help = 'Define dinheiro de um jogador (cash/bank)',
    params = {
        { name = 'id', help = TARGET_HELP },
        { name = 'tipo', type = 'string', help = 'cash ou bank' },
        { name = 'valor', type = 'number', help = 'Valor' },
    },
}, function(source, args)
    local target = targetFrom(source, args.id)
    if not target then return end
    if not Permissions.RequireStaffOnTarget(source, target) then return end

    local moneyType = string.lower(args.tipo)
    if moneyType ~= 'cash' and moneyType ~= 'bank' then
        Helpers.notify(source, 'Tipo invalido. Use cash ou bank.', 'error')
        return
    end

    local amount = Guards.clampMoney(args.valor)
    local player = Helpers.getPlayer(target)
    player.Functions.SetMoney(moneyType, amount, 'domani_admin_setmoney')
    Helpers.notify(source, ('%s de %s definido para $%s.'):format(moneyType, Helpers.getCharName(target), amount), 'success')
    Logs.Action('setmoney', 'Set money', source, target, 'Dinheiro definido', { ['Tipo'] = moneyType, ['Valor'] = amount })
end)

-- =============================================================================
-- /ugroups - Mostra os grupos de um jogador online (staff, job, gangue, etc.)
-- =============================================================================

staffCmd('ugroups', {
    help = 'Mostra staff, empregos, gangues e VIP de um jogador',
    params = { { name = 'id', help = TARGET_HELP .. ' ou CitizenID (offline)' } },
}, function(source, args)
    PlayerInfo.ShowGroupsPanel(source, args.id)
end)

-- =============================================================================
-- /listalogin - Mostra os ultimos logins de um jogador (ID online ou CitizenID)
-- =============================================================================

staffCmd('listalogin', {
    help = 'Mostra os ultimos logins de um jogador',
    params = { { name = 'id', help = TARGET_HELP .. ' ou CitizenID (offline)' } },
}, function(source, args)
    PlayerInfo.ShowLoginPanel(source, args.id)
end)

-- =============================================================================
-- /trocarid - Troca o CitizenID fixo de um personagem (COO+)
-- =============================================================================

staffCmd('trocarid', {
    help = 'Troca o CitizenID fixo de um personagem',
}, function(source)
    TriggerClientEvent('domani_admin:client:openTrocarIdMenu', source)
end)

-- =============================================================================
-- /vec2 /vec3 /vec4 /heading - Copia coordenadas para a area de transferencia
-- =============================================================================

local function copyCoordsCmd(name, dataType, help)
    staffCmd(name, { help = help }, function(source)
        TriggerClientEvent('domani_admin:client:copyCoords', source, dataType)
    end, name)
end

copyCoordsCmd('vec2', 'vec2', 'Copia vec2(x, y) da sua posicao')
copyCoordsCmd('vec3', 'vec3', 'Copia vec3(x, y, z) da sua posicao')
copyCoordsCmd('vec4', 'vec4', 'Copia vec4(x, y, z, heading) da sua posicao')
copyCoordsCmd('heading', 'heading', 'Copia o heading (rotacao) da sua posicao')

print('[domani_admin] Comandos staff registrados (server/commands.lua).')
print('[domani_admin] /dv e /dvarea sao a fonte unica (qbx_core /dv legado exige useDomaniAdminCommands = false).')
