local Helpers = require 'server.helpers'
local Permissions = require 'server.permissions'
local Logs = require 'server.logs'
local PermConfig = require 'config.permissions'

local MenuConfig = DomaniGroupsMenuConfig or {}

local GroupsMenu = {}

local function sortByLabel(options)
    table.sort(options, function(a, b)
        return a.label:lower() < b.label:lower()
    end)
    return options
end

local function sortByGrade(options)
    table.sort(options, function(a, b)
        return tonumber(a.value) < tonumber(b.value)
    end)
    return options
end

function GroupsMenu.GetOrgOptions(kind)
    kind = tostring(kind or ''):lower()
    local options = {}

    if kind == 'job' then
        local jobs = exports.qbx_core:GetJobs()
        for name, job in pairs(jobs) do
            options[#options + 1] = {
                value = name,
                label = ('%s (%s)'):format(job.label or name, name),
            }
        end
    elseif kind == 'gang' then
        local gangs = exports.qbx_core:GetGangs()
        for name, gang in pairs(gangs) do
            options[#options + 1] = {
                value = name,
                label = ('%s (%s)'):format(gang.label or name, name),
            }
        end
    end

    return sortByLabel(options)
end

function GroupsMenu.GetGradeOptions(kind, orgName)
    kind = tostring(kind or ''):lower()
    orgName = tostring(orgName or ''):lower()
    local options = {}

    local def
    if kind == 'job' then
        def = exports.qbx_core:GetJobs()[orgName]
    elseif kind == 'gang' then
        def = exports.qbx_core:GetGangs()[orgName]
    end

    if not def or not def.grades then return options end

    for gradeLevel, grade in pairs(def.grades) do
        options[#options + 1] = {
            value = tostring(gradeLevel),
            label = ('[%s] %s'):format(gradeLevel, grade.name or gradeLevel),
        }
    end

    return sortByGrade(options)
end

function GroupsMenu.Assign(source, targetId, kind, orgName, grade)
    source = tonumber(source)
    targetId = math.floor(tonumber(targetId) or 0)
    kind = tostring(kind or ''):lower()
    orgName = tostring(orgName or ''):lower()
    grade = tonumber(grade) or 0

    if not Permissions.RequireStaff(source, PermConfig.commands.addjob) then
        return false, 'Sem permissao.'
    end

    if targetId <= 0 then return false, 'ID invalido.' end
    if kind ~= 'job' and kind ~= 'gang' then return false, 'Tipo invalido.' end
    if orgName == '' then return false, 'Organizacao invalida.' end
    if not Helpers.isOnline(targetId) then return false, 'Jogador offline.' end
    if not Permissions.RequireStaffOnTarget(source, targetId) then return false, 'Sem permissao sobre o alvo.' end

    local player = Helpers.getPlayer(targetId)
    if not player then return false, 'Jogador nao encontrado.' end

    local def = kind == 'job'
        and exports.qbx_core:GetJobs()[orgName]
        or exports.qbx_core:GetGangs()[orgName]

    if not def then return false, 'Organizacao nao encontrada.' end
    if not def.grades or not def.grades[grade] then return false, 'Cargo invalido.' end

    local requestedGrade = grade
    local success, err
    if kind == 'job' then
        success, err = player.Functions.SetJob(orgName, grade)
    else
        success, err = player.Functions.SetGang(orgName, grade)
    end

    if not success then
        local message = (err and err.message) or 'Falha ao definir organizacao.'
        if message == 'player already has maximum amount of jobs allowed' then
            message = 'Limite de empregos atingido. Remova o emprego atual antes de definir outro.'
        end
        return false, message
    end

    if kind == 'gang' then
        player = Helpers.getPlayer(targetId)
        local actualGrade = player and player.PlayerData.gang and player.PlayerData.gang.grade and player.PlayerData.gang.grade.level
        if actualGrade ~= nil and actualGrade ~= requestedGrade then
            grade = actualGrade
            local requestedLabel = def.grades[requestedGrade] and def.grades[requestedGrade].name or requestedGrade
            local assignedLabel = def.grades[grade] and def.grades[grade].name or grade
            Helpers.notify(source, ('Cargo %s lotado. %s foi definido como %s.'):format(
                requestedLabel,
                Helpers.getCharName(targetId),
                assignedLabel
            ), 'inform')
        end
    end

    local orgLabel = def.label or orgName
    local gradeLabel = def.grades[grade].name or grade
    local kindLabel = kind == 'job' and 'Emprego' or 'Gangue'
    local title = kind == 'job' and 'Definir emprego' or 'Definir gangue'

    Helpers.notify(source, ('%s %s definido para %s.'):format(kindLabel, orgLabel, Helpers.getCharName(targetId)), 'success')
    Helpers.notify(targetId, ('Seu %s foi definido como %s — %s.'):format(
        kind == 'job' and 'emprego' or 'gangue',
        orgLabel,
        gradeLabel
    ), 'inform')

    Logs.Action('addjob', title, source, targetId, ('%s alterado'):format(kindLabel), {
        ['Tipo'] = kindLabel,
        ['Organizacao'] = ('%s (%s)'):format(orgLabel, orgName),
        ['Cargo'] = ('[%s] %s'):format(grade, gradeLabel),
    })

    return true
end

lib.callback.register('domani_admin:server:hasAddJobPerm', function(source)
    return Permissions.RequireStaff(source, PermConfig.commands.addjob)
end)

lib.callback.register('domani_admin:server:getGroupOrgOptions', function(source, kind)
    if not Permissions.RequireStaff(source, PermConfig.commands.addjob) then return nil end
    local options = GroupsMenu.GetOrgOptions(kind)
    if #options == 0 then return nil end
    return { options = options }
end)

lib.callback.register('domani_admin:server:getGroupGradeOptions', function(source, payload)
    if not Permissions.RequireStaff(source, PermConfig.commands.addjob) then return nil end
    if type(payload) ~= 'table' then return nil end

    local options = GroupsMenu.GetGradeOptions(payload.kind, payload.orgName)
    if #options == 0 then return nil end

    return {
        title = MenuConfig.stepGradeTitle or 'Selecionar cargo',
        options = options,
    }
end)

lib.callback.register('domani_admin:server:assignGroup', function(source, payload)
    if type(payload) ~= 'table' then return false, 'Payload invalido.' end
    return GroupsMenu.Assign(source, payload.targetId, payload.kind, payload.orgName, payload.grade)
end)

return GroupsMenu
