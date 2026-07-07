local Settings = {}

function Settings.getInt(scope, key, default)
    local row = MySQL.single.await(
        'SELECT value_int FROM domani_settings WHERE scope = ? AND key_name = ? LIMIT 1',
        { scope, key }
    )
    if row and row.value_int ~= nil then
        return tonumber(row.value_int) or default
    end
    return default
end

function Settings.setInt(scope, key, value)
    MySQL.insert.await(
        [[INSERT INTO domani_settings (scope, key_name, value_int)
          VALUES (?, ?, ?)
          ON DUPLICATE KEY UPDATE value_int = VALUES(value_int), updated_at = CURRENT_TIMESTAMP]],
        { scope, key, tonumber(value) or 0 }
    )
end

function Settings.bumpIntMax(scope, key, minimum)
    minimum = tonumber(minimum) or 0
    MySQL.insert.await(
        [[INSERT INTO domani_settings (scope, key_name, value_int)
          VALUES (?, ?, ?)
          ON DUPLICATE KEY UPDATE value_int = GREATEST(value_int, VALUES(value_int)), updated_at = CURRENT_TIMESTAMP]],
        { scope, key, minimum }
    )
end

function Settings.getText(scope, key, default)
    local row = MySQL.single.await(
        'SELECT value_text FROM domani_settings WHERE scope = ? AND key_name = ? LIMIT 1',
        { scope, key }
    )
    if row and row.value_text and row.value_text ~= '' then
        return row.value_text
    end
    return default
end

function Settings.setText(scope, key, value)
    MySQL.insert.await(
        [[INSERT INTO domani_settings (scope, key_name, value_text)
          VALUES (?, ?, ?)
          ON DUPLICATE KEY UPDATE value_text = VALUES(value_text), updated_at = CURRENT_TIMESTAMP]],
        { scope, key, tostring(value or '') }
    )
end

function Settings.isMigrationDone(version)
    return Settings.getText('migration', version, '') == '1'
end

function Settings.markMigrationDone(version)
    Settings.setText('migration', version, '1')
end

return Settings
