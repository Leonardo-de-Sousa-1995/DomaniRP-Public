local Helpers = require 'server.helpers'
local Permissions = require 'server.permissions'
local Logs = require 'server.logs'
local Config = require 'config.whitelist'

local Whitelist = {}

local function trim(value)
    return tostring(value or ''):gsub('^%s+', ''):gsub('%s+$', '')
end

local function discordLink()
    local link = trim(Config.discordLink)
    if link == '' then return 'Discord do servidor' end
    if not link:find('^https?://') then
        return link:find('discord%.gg') and link or ('discord.gg/%s'):format(link:gsub('^discord%.gg/', ''))
    end
    return link
end

local function parseIdentifierFromSource(source)
    source = tonumber(source)
    if not source then return nil end

    return {
        license = GetPlayerIdentifierByType(source --[[@as string]], 'license2')
            or GetPlayerIdentifierByType(source --[[@as string]], 'license'),
        license2 = GetPlayerIdentifierByType(source --[[@as string]], 'license2'),
        discord = GetPlayerIdentifierByType(source --[[@as string]], 'discord'),
        fivem = GetPlayerIdentifierByType(source --[[@as string]], 'fivem'),
        steam = GetPlayerIdentifierByType(source --[[@as string]], 'steam'),
    }
end

local function splitIdentifier(raw)
    raw = trim(raw)
    if raw == '' then return nil end

    local idType, idValue = raw:match('^([^:]+):(.+)$')
    if idType and idValue then
        idType = idType:lower()
        if idType == 'identifier' then
            idType, idValue = idValue:match('^([^:]+):(.+)$')
        end
        if idType and idValue then
            return idType:lower(), trim(idValue)
        end
    end

    return nil
end

function Whitelist.parseTargetInput(input)
    input = trim(input)
    if input == '' then return nil, 'Informe um ID de conexao ou identificador (ex: fivem:123, discord:123).' end

    local asNumber = tonumber(input)
    if asNumber and Helpers.isOnline(asNumber) then
        local ids = parseIdentifierFromSource(asNumber)
        if ids and ids.license then
            local idType = ids.license2 and 'license2' or 'license'
            local idValue = ids.license:match('^[^:]+:(.+)$') or ids.license
            return {
                idType = idType,
                idValue = idValue,
                rawIdentifier = ids.license,
                targetName = GetPlayerName(asNumber) or ('ID %s'):format(asNumber),
                source = asNumber,
            }
        end
        return nil, 'Nao foi possivel ler os identificadores desse jogador.'
    end

    local idType, idValue = splitIdentifier(input)
    if not idType then
        return nil, 'Formato invalido. Use fivem:ID, discord:ID ou license:hash.'
    end

    if idType == 'license' or idType == 'license2' then
        return {
            idType = idType,
            idValue = idValue,
            rawIdentifier = ('%s:%s'):format(idType, idValue),
            targetName = input,
        }
    end

    if idType == 'discord' or idType == 'fivem' or idType == 'steam' then
        return {
            idType = idType,
            idValue = idValue,
            rawIdentifier = ('%s:%s'):format(idType, idValue),
            targetName = input,
        }
    end

    return nil, ('Tipo de identificador nao suportado: %s'):format(idType)
end

local function principalFor(idType, idValue)
    return ('identifier.%s:%s'):format(idType, idValue)
end

function Whitelist.applyAce(idType, idValue)
    lib.addPrincipal(principalFor(idType, idValue), Config.principalGroup)
end

function Whitelist.removeAce(idType, idValue)
    lib.removePrincipal(principalFor(idType, idValue), Config.principalGroup)
end

function Whitelist.loadAll()
    if not Config.enabled then return end

    local rows = MySQL.query.await([[
        SELECT id_type, id_value FROM domani_whitelist WHERE active = 1
    ]]) or {}

    for i = 1, #rows do
        local row = rows[i]
        Whitelist.applyAce(row.id_type, row.id_value)
    end

    print(('[domani_admin] Whitelist: %s entrada(s) carregada(s).'):format(#rows))
end

local function formatPublicIds(source)
    local ids = parseIdentifierFromSource(source) or {}
    local lines = {}

    if ids.fivem then
        local value = ids.fivem:match('^[^:]+:(.+)$') or ids.fivem
        lines[#lines + 1] = ('FiveM: %s'):format(value)
    end

    if ids.discord then
        local value = ids.discord:match('^[^:]+:(.+)$') or ids.discord
        lines[#lines + 1] = ('Discord: %s'):format(value)
    end

    if ids.license then
        local value = ids.license:match('^[^:]+:(.+)$') or ids.license
        lines[#lines + 1] = ('License: %s'):format(value)
    end

    if #lines == 0 then
        lines[1] = 'Nenhum identificador encontrado — entre em contato com a staff.'
    end

    return table.concat(lines, '\n')
end

function Whitelist.IsStaffBypass(source)
    if not Config.staffBypass then return false end
    return Permissions.IsStaffMember(source)
end

function Whitelist.BuildWhitelistConnectingMessage(source, name)
    if not Config.enabled then return nil end

    return table.concat({
        ('Ola, %s! Verificando whitelist...'):format(name or 'jogador'),
        '',
        'Seus IDs (envie no Discord para solicitar WL):',
        formatPublicIds(source),
        '',
        ('Discord: %s'):format(discordLink()),
    }, '\n')
end

function Whitelist.BuildWhitelistDenyMessage(source)
    if not Config.enabled then return nil end

    return table.concat({
        'Voce ainda nao possui whitelist neste servidor.',
        '',
        'Seus IDs para solicitar liberacao:',
        formatPublicIds(source),
        '',
        ('Acesse %s e abra um ticket pedindo whitelist.'):format(discordLink()),
        'A equipe liberara com /wl apos aprovacao.',
    }, '\n')
end

function Whitelist.grant(staffSource, input, note)
    local parsed, err = Whitelist.parseTargetInput(input)
    if not parsed then return false, err end

    local existing = MySQL.single.await([[
        SELECT id, active FROM domani_whitelist
        WHERE id_type = ? AND id_value = ? LIMIT 1
    ]], { parsed.idType, parsed.idValue })

    if existing and existing.active == 1 then
        return false, 'Este identificador ja esta na whitelist.'
    end

    local staffName = staffSource > 0 and Helpers.getCharName(staffSource) or 'Console'
    local staffCitizenId = staffSource > 0 and (Helpers.getCitizenId(staffSource) or '') or ''

    if existing then
        MySQL.update.await([[
            UPDATE domani_whitelist
            SET active = 1, target_name = ?, note = ?, staff_name = ?, staff_citizenid = ?,
                removed_at = NULL, created_at = CURRENT_TIMESTAMP
            WHERE id = ?
        ]], {
            parsed.targetName,
            note or '',
            staffName,
            staffCitizenId,
            existing.id,
        })
    else
        MySQL.insert.await([[
            INSERT INTO domani_whitelist
                (id_type, id_value, target_name, note, staff_name, staff_citizenid, active)
            VALUES (?, ?, ?, ?, ?, ?, 1)
        ]], {
            parsed.idType,
            parsed.idValue,
            parsed.targetName,
            note or '',
            staffName,
            staffCitizenId,
        })
    end

    Whitelist.applyAce(parsed.idType, parsed.idValue)

    Logs.StaffAction({
        category = 'whitelist',
        title = 'Whitelist adicionada',
        action = ('Liberou whitelist para %s'):format(parsed.rawIdentifier or input),
        staffSrc = staffSource,
        targetSrc = parsed.source,
        details = {
            Identificador = parsed.rawIdentifier or input,
            Nome = parsed.targetName or '-',
            Observacao = note and note ~= '' and note or '-',
        },
        color = 'success',
    })

    return true, parsed
end

function Whitelist.revoke(staffSource, input, reason)
    local parsed, err = Whitelist.parseTargetInput(input)
    if not parsed then return false, err end

    local row = MySQL.single.await([[
        SELECT id FROM domani_whitelist
        WHERE id_type = ? AND id_value = ? AND active = 1 LIMIT 1
    ]], { parsed.idType, parsed.idValue })

    if not row then
        return false, 'Identificador nao encontrado na whitelist ativa.'
    end

    local staffName = staffSource > 0 and Helpers.getCharName(staffSource) or 'Console'

    MySQL.update.await([[
        UPDATE domani_whitelist
        SET active = 0, removed_at = CURRENT_TIMESTAMP, note = CONCAT(IFNULL(note, ''), ?)
        WHERE id = ?
    ]], {
        reason and reason ~= '' and (' | Removido: ' .. reason) or '',
        row.id,
    })

    Whitelist.removeAce(parsed.idType, parsed.idValue)

    Logs.StaffAction({
        category = 'whitelist',
        title = 'Whitelist removida',
        action = ('Removeu whitelist de %s'):format(parsed.rawIdentifier or input),
        staffSrc = staffSource,
        targetSrc = parsed.source,
        details = {
            Identificador = parsed.rawIdentifier or input,
            Motivo = reason and reason ~= '' and reason or '-',
        },
        color = 'warning',
    })

    return true, parsed
end

local PermConfig = require 'config.permissions'

local function staffCmd(name, def, handler, permKey)
    permKey = permKey or name
    local required = PermConfig.commands[permKey] or 'pleno'

    lib.addCommand(name, def, function(source, args, raw)
        if not Permissions.RequireStaff(source, required) then return end
        handler(source, args, raw)
    end)
end

staffCmd('wl', {
    help = 'Libera whitelist (ID online, fivem:, discord: ou license:)',
    params = {
        { name = 'alvo', help = 'ID de conexao ou identificador' },
        { name = 'obs', type = 'string', help = 'Observacao opcional', optional = true },
    },
}, function(source, args)
    local ok, result = Whitelist.grant(source, args.alvo, args.obs)
    if not ok then
        Helpers.notify(source, result, 'error')
        return
    end

    Helpers.notify(source, ('Whitelist liberada: %s'):format(result.rawIdentifier or args.alvo), 'success')
end)

staffCmd('unwl', {
    help = 'Remove whitelist de um identificador',
    params = {
        { name = 'alvo', help = 'ID de conexao ou identificador' },
        { name = 'motivo', type = 'string', help = 'Motivo opcional', optional = true },
    },
}, function(source, args)
    local ok, result = Whitelist.revoke(source, args.alvo, args.motivo)
    if not ok then
        Helpers.notify(source, result, 'error')
        return
    end

    Helpers.notify(source, ('Whitelist removida: %s'):format(result.rawIdentifier or args.alvo), 'success')
end)

staffCmd('wllista', {
    help = 'Lista entradas ativas da whitelist',
}, function(source)
    local rows = MySQL.query.await([[
        SELECT id_type, id_value, target_name, staff_name, created_at
        FROM domani_whitelist WHERE active = 1 ORDER BY created_at DESC LIMIT 25
    ]]) or {}

    if #rows == 0 then
        Helpers.notify(source, 'Nenhuma entrada na whitelist.', 'inform')
        return
    end

    local lines = {}
    for i = 1, #rows do
        local row = rows[i]
        lines[#lines + 1] = ('%s:%s — %s (por %s)'):format(
            row.id_type, row.id_value, row.target_name or '-', row.staff_name or '-'
        )
    end

    Helpers.notify(source, table.concat(lines, '\n'), 'inform')
end, 'wllista')

CreateThread(function()
    Wait(2500)
    pcall(Whitelist.loadAll)
end)

exports('IsWhitelistStaffBypass', Whitelist.IsStaffBypass)
exports('BuildWhitelistConnectingMessage', Whitelist.BuildWhitelistConnectingMessage)
exports('BuildWhitelistDenyMessage', Whitelist.BuildWhitelistDenyMessage)

return Whitelist
