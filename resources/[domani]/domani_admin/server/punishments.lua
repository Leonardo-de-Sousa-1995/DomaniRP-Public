local Punishments = {}

local PRISON_SELECT = [[
    id, target_citizenid AS citizenid, target_name, subtype AS adv_type, label AS adv_label,
    observation, minutes AS total_minutes, sentence_end, staff_citizenid, staff_name,
    JSON_UNQUOTE(JSON_EXTRACT(payload_json, '$.saved_appearance')) AS saved_appearance,
    active, created_at, updated_at
]]

function Punishments.mapPrisonRow(row)
    return row
end

function Punishments.insertAdv(data)
    return MySQL.insert.await(
        [[INSERT INTO domani_punishments
            (punishment_type, target_citizenid, target_name, staff_citizenid, staff_name,
             subtype, reason, observation, minutes, active)
          VALUES ('adv', ?, ?, ?, ?, ?, ?, ?, ?, 1)]],
        {
            data.target_citizenid,
            data.target_name or '',
            data.staff_citizenid or '',
            data.staff_name or '',
            data.adv_type or data.subtype or '',
            data.reason or '',
            data.observation or '',
            tonumber(data.minutes) or 0,
        }
    )
end

function Punishments.countAdvs(citizenid)
    return MySQL.scalar.await(
        [[SELECT COUNT(*) FROM domani_punishments
          WHERE punishment_type = 'adv' AND target_citizenid = ?]],
        { citizenid }
    ) or 0
end

function Punishments.getRecentAdvs(citizenid, limit)
    limit = limit or 10
    return MySQL.query.await(
        [[SELECT subtype AS adv_type, minutes, observation, reason,
                 DATE_FORMAT(created_at, '%d/%m/%Y %H:%i') AS created_at, staff_name
          FROM domani_punishments
          WHERE punishment_type = 'adv' AND target_citizenid = ?
          ORDER BY id DESC LIMIT ?]],
        { citizenid, limit }
    ) or {}
end

function Punishments.getActivePrison(citizenid)
    return MySQL.single.await(
        ('SELECT %s FROM domani_punishments WHERE punishment_type = \'prison\' AND target_citizenid = ? AND active = 1 LIMIT 1'):format(PRISON_SELECT),
        { citizenid }
    )
end

function Punishments.getPrisonRecord(citizenid)
    return MySQL.single.await(
        ('SELECT %s FROM domani_punishments WHERE punishment_type = \'prison\' AND target_citizenid = ? ORDER BY id DESC LIMIT 1'):format(PRISON_SELECT),
        { citizenid }
    )
end

function Punishments.insertPrison(data)
    return MySQL.insert.await(
        [[INSERT INTO domani_punishments
            (punishment_type, target_citizenid, target_name, staff_citizenid, staff_name,
             subtype, label, reason, observation, minutes, sentence_end, active, payload_json)
          VALUES ('prison', ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 1, ?)]],
        {
            data.citizenid or data.target_citizenid,
            data.target_name or '',
            data.staff_citizenid or '',
            data.staff_name or '',
            data.adv_type or data.subtype or '',
            data.adv_label or data.label or '',
            data.observation or data.reason or '',
            data.observation or '',
            tonumber(data.total_minutes) or tonumber(data.minutes) or 0,
            tonumber(data.sentence_end) or 0,
            data.saved_appearance and json.encode({ saved_appearance = data.saved_appearance }) or nil,
        }
    )
end

function Punishments.updatePrison(citizenid, data)
    MySQL.update.await(
        [[UPDATE domani_punishments SET
            sentence_end = ?, minutes = ?, subtype = ?, label = ?, observation = ?,
            staff_citizenid = ?, staff_name = ?, target_name = ?, active = 1,
            payload_json = COALESCE(?, payload_json), updated_at = NOW()
          WHERE punishment_type = 'prison' AND target_citizenid = ? AND active = 1]],
        {
            data.sentence_end,
            data.total_minutes or data.minutes,
            data.adv_type or data.subtype,
            data.adv_label or data.label,
            data.observation,
            data.staff_citizenid,
            data.staff_name,
            data.target_name,
            data.payload_json,
            citizenid,
        }
    )
end

function Punishments.deactivatePrison(citizenid)
    MySQL.update.await(
        [[UPDATE domani_punishments SET active = 0, updated_at = NOW()
          WHERE punishment_type = 'prison' AND target_citizenid = ? AND active = 1]],
        { citizenid }
    )
end

function Punishments.updatePrisonAppearance(citizenid, appearanceJson)
    MySQL.update.await(
        [[UPDATE domani_punishments SET payload_json = ?, updated_at = NOW()
          WHERE punishment_type = 'prison' AND target_citizenid = ? AND active = 1]],
        { json.encode({ saved_appearance = appearanceJson }), citizenid }
    )
end

function Punishments.deactivateBansByLicense(license)
    MySQL.update.await(
        [[UPDATE domani_punishments SET active = 0, removed_at = NOW()
          WHERE punishment_type = 'ban' AND target_license = ? AND active = 1]],
        { license }
    )
end

function Punishments.insertBan(data)
    local payload = nil
    if data.duration_label then
        payload = json.encode({ duration_label = data.duration_label })
    end
    return MySQL.insert.await(
        [[INSERT INTO domani_punishments
            (punishment_type, target_citizenid, target_name, target_license, target_discord,
             staff_citizenid, staff_name, subtype, label, observation, reason,
             expire_unix, active, payload_json)
          VALUES ('ban', ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 1, ?)]],
        {
            data.target_citizenid or '',
            data.target_name or '',
            data.target_license,
            data.target_discord or '',
            data.staff_citizenid or '',
            data.staff_name or '',
            data.ban_type or data.subtype or '',
            data.ban_label or data.label or '',
            data.observation or '',
            data.reason or '',
            tonumber(data.expire) or tonumber(data.expire_unix) or 0,
            payload,
        }
    )
end

function Punishments.getActiveBanByLicense(license)
    local row = MySQL.single.await(
        [[SELECT id, target_name, target_citizenid, target_license, target_discord,
                 staff_citizenid, staff_name, subtype AS ban_type, label AS ban_label,
                 observation, reason, expire_unix AS expire,
                 JSON_UNQUOTE(JSON_EXTRACT(payload_json, '$.duration_label')) AS duration_label,
                 active, created_at, removed_at, removed_by, remove_reason
          FROM domani_punishments
          WHERE punishment_type = 'ban' AND target_license = ? AND active = 1
          ORDER BY id DESC LIMIT 1]],
        { license }
    )
    return row
end

function Punishments.getActiveBanByCitizenId(citizenid)
    return MySQL.single.await(
        [[SELECT id FROM domani_punishments
          WHERE punishment_type = 'ban' AND target_citizenid = ? AND active = 1 LIMIT 1]],
        { citizenid }
    )
end

function Punishments.removeBanByLicense(license, removedBy, removeReason)
    MySQL.update.await(
        [[UPDATE domani_punishments SET active = 0, removed_at = NOW(), removed_by = ?, remove_reason = ?
          WHERE punishment_type = 'ban' AND target_license = ? AND active = 1]],
        { removedBy or '', removeReason or '', license }
    )
end

return Punishments
