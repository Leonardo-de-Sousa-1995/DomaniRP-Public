local Settings = require 'server.settings'

local Migrate = {}
local retentionStarted = false

local function tableExists(name)
    local row = MySQL.single.await(
        'SELECT COUNT(*) AS c FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = ?',
        { name }
    )
    return row and tonumber(row.c or 0) > 0
end

local function createSchemas()
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS domani_settings (
            scope VARCHAR(64) NOT NULL DEFAULT 'global',
            key_name VARCHAR(128) NOT NULL,
            value_text TEXT DEFAULT NULL,
            value_int BIGINT DEFAULT NULL,
            updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
            PRIMARY KEY (scope, key_name)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
    ]])

    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS domani_punishments (
            id INT UNSIGNED NOT NULL AUTO_INCREMENT,
            punishment_type ENUM('adv', 'ban', 'prison') NOT NULL,
            target_citizenid VARCHAR(64) DEFAULT NULL,
            target_name VARCHAR(128) DEFAULT '',
            target_license VARCHAR(128) DEFAULT NULL,
            target_discord VARCHAR(64) DEFAULT NULL,
            staff_citizenid VARCHAR(64) DEFAULT '',
            staff_name VARCHAR(128) DEFAULT '',
            subtype VARCHAR(64) DEFAULT '',
            label VARCHAR(128) DEFAULT '',
            reason TEXT NOT NULL,
            observation TEXT DEFAULT NULL,
            minutes INT NOT NULL DEFAULT 0,
            expire_unix INT DEFAULT NULL,
            sentence_end INT DEFAULT NULL,
            active TINYINT(1) NOT NULL DEFAULT 1,
            removed_at DATETIME DEFAULT NULL,
            removed_by VARCHAR(128) DEFAULT '',
            remove_reason TEXT DEFAULT NULL,
            payload_json JSON DEFAULT NULL,
            created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
            updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
            PRIMARY KEY (id),
            INDEX idx_type_target (punishment_type, target_citizenid),
            INDEX idx_type_active (punishment_type, active),
            INDEX idx_target_license (target_license),
            INDEX idx_created (created_at)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
    ]])

    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS domani_dashboard_snapshots (
            id INT UNSIGNED NOT NULL AUTO_INCREMENT,
            snapshot_type ENUM('city', 'org') NOT NULL,
            org_type VARCHAR(8) DEFAULT NULL,
            org_key VARCHAR(64) DEFAULT NULL,
            org_label VARCHAR(128) DEFAULT NULL,
            metrics_json JSON NOT NULL,
            recorded_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
            PRIMARY KEY (id),
            INDEX idx_type_recorded (snapshot_type, recorded_at),
            INDEX idx_org_recorded (snapshot_type, org_type, org_key, recorded_at)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
    ]])

    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS domani_whitelist (
            id INT UNSIGNED NOT NULL AUTO_INCREMENT,
            id_type VARCHAR(16) NOT NULL,
            id_value VARCHAR(128) NOT NULL,
            target_name VARCHAR(128) DEFAULT '',
            note TEXT DEFAULT NULL,
            staff_name VARCHAR(128) DEFAULT '',
            staff_citizenid VARCHAR(64) DEFAULT '',
            active TINYINT(1) NOT NULL DEFAULT 1,
            created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
            removed_at DATETIME DEFAULT NULL,
            PRIMARY KEY (id),
            UNIQUE KEY uk_whitelist_ident (id_type, id_value),
            INDEX idx_active (active)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
    ]])

    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS domani_identity_events (
            id INT UNSIGNED NOT NULL AUTO_INCREMENT,
            profile_id INT UNSIGNED DEFAULT NULL,
            event_type ENUM('connection', 'identity_check', 'social_check', 'link') NOT NULL,
            user_id VARCHAR(64) DEFAULT NULL,
            discord_id VARCHAR(32) DEFAULT NULL,
            risk_level VARCHAR(16) DEFAULT 'CLEAN',
            payload_json JSON DEFAULT NULL,
            created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
            PRIMARY KEY (id),
            INDEX idx_profile_type (profile_id, event_type),
            INDEX idx_discord_created (discord_id, created_at),
            INDEX idx_created (created_at)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
    ]])
end

local function migrateCitizenIdCounter()
    if not tableExists('domani_citizenid_counter') then return end
    local nextId = MySQL.scalar.await('SELECT next_id FROM domani_citizenid_counter WHERE id = 1')
    if nextId then
        Settings.bumpIntMax('citizenid', 'next_auto_id', tonumber(nextId) or 1000)
    end
end

local function migratePunishments()
    local count = MySQL.scalar.await('SELECT COUNT(*) FROM domani_punishments') or 0
    if count > 0 then return end

    if tableExists('domani_admin_advs') then
        MySQL.query.await([[
            INSERT INTO domani_punishments
                (punishment_type, target_citizenid, target_name, staff_citizenid, staff_name,
                 subtype, reason, observation, minutes, active, created_at)
            SELECT 'adv', target_citizenid, target_name, staff_citizenid, staff_name,
                   adv_type, reason, observation, minutes, 1, created_at
            FROM domani_admin_advs
        ]])
    end

    if tableExists('domani_admin_bans') then
        MySQL.query.await([[
            INSERT INTO domani_punishments
                (punishment_type, target_citizenid, target_name, target_license, target_discord,
                 staff_citizenid, staff_name, subtype, label, reason, observation,
                 expire_unix, active, removed_at, removed_by, remove_reason, payload_json, created_at)
            SELECT 'ban', target_citizenid, target_name, target_license, target_discord,
                   staff_citizenid, staff_name, ban_type, ban_label, reason, observation,
                   expire, active, removed_at, removed_by, remove_reason,
                   JSON_OBJECT('duration_label', duration_label), created_at
            FROM domani_admin_bans
        ]])
    end

    if tableExists('domani_admin_prison_sentences') then
        MySQL.query.await([[
            INSERT INTO domani_punishments
                (punishment_type, target_citizenid, target_name, staff_citizenid, staff_name,
                 subtype, label, reason, observation, minutes, sentence_end, active,
                 payload_json, created_at, updated_at)
            SELECT 'prison', citizenid, target_name, staff_citizenid, staff_name,
                   adv_type, adv_label, observation, observation, total_minutes, sentence_end, active,
                   JSON_OBJECT('saved_appearance', saved_appearance), created_at, updated_at
            FROM domani_admin_prison_sentences
        ]])
    end
end

local function migrateDashboardSnapshots()
    local count = MySQL.scalar.await(
        "SELECT COUNT(*) FROM domani_dashboard_snapshots WHERE snapshot_type = 'city'"
    ) or 0
    if count > 0 then return end

    if tableExists('domani_dashboard_city_snapshots') then
        MySQL.query.await([[
            INSERT INTO domani_dashboard_snapshots (snapshot_type, metrics_json, recorded_at)
            SELECT 'city',
                JSON_OBJECT('online_players', online_players, 'total_cash', total_cash, 'total_bank', total_bank),
                recorded_at
            FROM domani_dashboard_city_snapshots
        ]])
    end

    if tableExists('domani_dashboard_org_snapshots') then
        MySQL.query.await([[
            INSERT INTO domani_dashboard_snapshots (snapshot_type, org_type, org_key, org_label, metrics_json, recorded_at)
            SELECT 'org', org_type, org_key, org_label,
                JSON_OBJECT('online_count', online_count), recorded_at
            FROM domani_dashboard_org_snapshots
        ]])
    end
end

local function migrateIdentityEvents()
    local count = MySQL.scalar.await('SELECT COUNT(*) FROM domani_identity_events') or 0
    if count > 0 then return end

    if tableExists('domani_identity_connections') then
        MySQL.query.await([[
            INSERT INTO domani_identity_events (profile_id, event_type, user_id, discord_id, payload_json, created_at)
            SELECT profile_id, 'connection', user_id, discord_id,
                JSON_OBJECT(
                    'license', license_identifier, 'license2', license2_identifier,
                    'fivem', fivem_identifier, 'steam', steam_identifier,
                    'live', live_identifier, 'xbl', xbl_identifier, 'ip_hash', ip_hash
                ), connected_at
            FROM domani_identity_connections
        ]])
    end

    if tableExists('domani_identity_links') then
        MySQL.query.await([[
            INSERT INTO domani_identity_events (profile_id, event_type, risk_level, payload_json, created_at)
            SELECT current_profile_id, 'link', risk_level,
                JSON_OBJECT(
                    'linked_profile_id', linked_profile_id,
                    'link_type', link_type,
                    'identifier_value', identifier_value,
                    'description', description,
                    'evidence', evidence_json
                ), created_at
            FROM domani_identity_links
        ]])
    end

    if tableExists('domani_sentinel_identity_checks') then
        MySQL.query.await([[
            INSERT INTO domani_identity_events (profile_id, event_type, user_id, discord_id, risk_level, payload_json, created_at)
            SELECT profile_id, 'identity_check', user_id, discord_id, identity_risk,
                JSON_OBJECT('links_count', links_count, 'links', links_json, 'identifiers', identifiers_json),
                checked_at
            FROM domani_sentinel_identity_checks
        ]])
    end
end

function Migrate.runRetention()
    pcall(function()
        MySQL.query.await('DELETE FROM domani_admin_login_history WHERE login_at < DATE_SUB(NOW(), INTERVAL 90 DAY)')
    end)
    pcall(function()
        MySQL.query.await('DELETE FROM domani_dashboard_snapshots WHERE recorded_at < DATE_SUB(NOW(), INTERVAL 60 DAY)')
    end)
    pcall(function()
        MySQL.query.await('DELETE FROM domani_dashboard_city_snapshots WHERE recorded_at < DATE_SUB(NOW(), INTERVAL 60 DAY)')
    end)
    pcall(function()
        MySQL.query.await('DELETE FROM domani_dashboard_org_snapshots WHERE recorded_at < DATE_SUB(NOW(), INTERVAL 60 DAY)')
    end)
    pcall(function()
        MySQL.query.await('DELETE FROM domani_security_audit_logs WHERE created_at < DATE_SUB(NOW(), INTERVAL 90 DAY)')
    end)
    pcall(function()
        MySQL.query.await('DELETE FROM domani_suspects WHERE banned = 0 AND created_at < DATE_SUB(NOW(), INTERVAL 60 DAY)')
    end)
    pcall(function()
        MySQL.query.await('DELETE FROM domani_identity_events WHERE created_at < DATE_SUB(NOW(), INTERVAL 90 DAY)')
    end)
    pcall(function()
        MySQL.query.await('DELETE FROM domani_sentinel_identity_checks WHERE checked_at < DATE_SUB(NOW(), INTERVAL 90 DAY)')
    end)
    pcall(function()
        MySQL.query.await([[
            DELETE FROM domani_security_discord_checks
            WHERE checked_at < DATE_SUB(NOW(), INTERVAL 90 DAY)
              AND id NOT IN (
                SELECT mid FROM (
                    SELECT MAX(id) AS mid FROM domani_security_discord_checks GROUP BY discord_id
                ) AS keep_latest
              )
        ]])
    end)
    print('[domani_admin] Retencao de logs executada.')
end

function Migrate.startRetentionLoop()
    if retentionStarted then return end
    retentionStarted = true
    CreateThread(function()
        Wait(60000)
        Migrate.runRetention()
        while true do
            Wait(24 * 60 * 60 * 1000)
            Migrate.runRetention()
        end
    end)
end

function Migrate.run()
    createSchemas()

    if not Settings.isMigrationDone('v1_unified_schema') then
        migrateCitizenIdCounter()
        migratePunishments()
        migrateDashboardSnapshots()
        migrateIdentityEvents()
        Settings.markMigrationDone('v1_unified_schema')
        print('[domani_admin] Migracao v1_unified_schema concluida.')
    end

    if Settings.getInt('citizenid', 'next_auto_id', 0) < 1000 then
        Settings.setInt('citizenid', 'next_auto_id', 1000)
    end

    Migrate.startRetentionLoop()
end

CreateThread(function()
    Wait(1000)
    pcall(Migrate.run)
end)

return Migrate
