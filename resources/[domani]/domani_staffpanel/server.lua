-----------------------------------------------------------------------------------------------------------------------------------------
-- DOMANI STAFF PANEL - SERVER QBOX/QBX
-----------------------------------------------------------------------------------------------------------------------------------------

local QBX = exports['qbx_core']

local Calls = {}
local CallCounter = 0
local StaffOpenPanels = {}
local PendingReviews = {}
local PlayerSessions = {}
local ColumnCache = {}
local InventorySessions = {}
local PanelDataCache = {}
local RefreshCooldowns = {}

local function panelCacheTtl()
    return math.max(5, tonumber(DomaniStaffPanel.PanelCacheSeconds) or 20)
end

local function getCachedPanelData(key, builder)
    local ttl = panelCacheTtl()
    local now = os.time()
    local entry = PanelDataCache[key]
    if entry and entry.data ~= nil and (now - entry.at) < ttl then
        return entry.data
    end

    local ok, data = pcall(builder)
    if not ok then
        print(('[domani_staffpanel] cache %s falhou: %s'):format(key, tostring(data)))
        return entry and entry.data or {}
    end

    PanelDataCache[key] = { at = now, data = data }
    return data
end

local function invalidatePanelCache()
    PanelDataCache = {}
end

local function checkRefreshCooldown(src)
    src = tonumber(src)
    if not src then return false end

    local seconds = math.max(1, tonumber(DomaniStaffPanel.RefreshCooldownSeconds) or 3)
    local now = os.time()
    local last = RefreshCooldowns[src]
    if last and (now - last) < seconds then
        return false
    end

    RefreshCooldowns[src] = now
    return true
end

local function guardPanelEvent(src, key, seconds)
    src = tonumber(src)
    if not src then return false end

    if GetResourceState('domani_admin') == 'started' then
        return exports.domani_admin:GuardEvent(src, ('staffpanel:%s'):format(key), seconds or 2)
    end

    return checkRefreshCooldown(src)
end

local function logPanelExploit(src, reason, details)
    src = tonumber(src)
    if not src then return end

    if GetResourceState('domani_admin') == 'started' then
        exports.domani_admin:LogExploit(src, reason, details)
        return
    end

    print(('[domani_staffpanel][EXPLOIT] src=%s reason=%s'):format(src, tostring(reason)))
end

local CallCooldowns = {}

-----------------------------------------------------------------------------------------------------------------------------------------
-- HELPERS GERAIS
-----------------------------------------------------------------------------------------------------------------------------------------

local function now()
    return os.time()
end

local function safeJsonDecode(value)
    if type(value) == 'table' then return value end
    if type(value) ~= 'string' or value == '' then return {} end

    local ok, decoded = pcall(json.decode, value)
    if ok and type(decoded) == 'table' then return decoded end
    return {}
end

local function trim(value)
    return tostring(value or ''):gsub('^%s+', ''):gsub('%s+$', '')
end

local function notify(src, ntype, description, time)
    if not src or tonumber(src) <= 0 then return end

    local oxType = 'inform'
    if ntype == 'sucesso' or ntype == 'success' then oxType = 'success' end
    if ntype == 'negado' or ntype == 'erro' or ntype == 'error' then oxType = 'error' end
    if ntype == 'aviso' or ntype == 'warning' then oxType = 'warning' end

    TriggerClientEvent('ox_lib:notify', src, {
        title = 'Domani Staff',
        description = tostring(description or ''),
        type = oxType,
        duration = time or 8000
    })
end

local function sendWebhook(title, message)
    if not DomaniStaffPanel.Webhook or DomaniStaffPanel.Webhook == '' then return end

    PerformHttpRequest(DomaniStaffPanel.Webhook, function() end, 'POST', json.encode({
        username = 'Domani Staff Panel',
        embeds = {{
            title = title,
            description = message,
            color = 11730954,
            footer = { text = os.date('%d/%m/%Y %H:%M:%S') }
        }}
    }), { ['Content-Type'] = 'application/json' })
end

local function dbExecute(query, params)
    params = params or {}
    local ok, err = pcall(function()
        MySQL.query.await(query, params)
    end)
    if not ok then print('[DOMANI STAFFPANEL][DB] execute falhou: '..tostring(err)) end
    return ok
end

local function dbInsert(query, params)
    params = params or {}
    local ok, result = pcall(function()
        return MySQL.insert.await(query, params)
    end)
    if ok then return result end
    print('[DOMANI STAFFPANEL][DB] insert falhou: '..tostring(result))
    return nil
end

local function dbFetch(query, params)
    params = params or {}
    local ok, result = pcall(function()
        return MySQL.query.await(query, params)
    end)
    if ok and result then return result end
    if not ok then print('[DOMANI STAFFPANEL][DB] fetch falhou: '..tostring(result)) end
    return {}
end

local function dbSingle(query, params)
    params = params or {}
    local ok, result = pcall(function()
        return MySQL.single.await(query, params)
    end)
    if ok then return result end
    return nil
end

local function tableHasColumn(tableName, columnName)
    local cacheKey = tableName..'.'..columnName
    if ColumnCache[cacheKey] ~= nil then return ColumnCache[cacheKey] end

    local rows = dbFetch(('SHOW COLUMNS FROM `%s` LIKE ?'):format(tableName), { columnName })
    ColumnCache[cacheKey] = rows and rows[1] ~= nil
    return ColumnCache[cacheKey]
end

local function tableExists(tableName)
    local rows = dbFetch('SHOW TABLES LIKE ?', { tableName })
    return rows and rows[1] ~= nil
end

local function formatSeconds(seconds)
    seconds = tonumber(seconds) or 0
    local hours = math.floor(seconds / 3600)
    local minutes = math.floor((seconds % 3600) / 60)
    if hours > 0 then return string.format('%dh %02dm', hours, minutes) end
    return string.format('%dm', minutes)
end

local function formatHoursShort(seconds)
    seconds = tonumber(seconds) or 0
    local hours = math.floor(seconds / 3600)
    if hours > 0 then return ('%dh'):format(hours) end
    local minutes = math.floor((seconds % 3600) / 60)
    return ('%dm'):format(minutes)
end

local function formatDateTime(value)
    if value == nil or value == '' then return '-' end

    if type(value) == 'number' then
        if value > 10000000000 then value = math.floor(value / 1000) end
        return os.date('%d/%m/%Y %H:%M', value)
    end

    local str = tostring(value)
    local y, m, d, h, min = str:match('(%d%d%d%d)[%-/](%d%d)[%-/](%d%d)[ T](%d%d):(%d%d)')
    if y then
        return ('%s/%s/%s %s:%s'):format(d, m, y, h, min)
    end

    return str
end

local function getDiscordIdentifier(src)
    for _, identifier in ipairs(GetPlayerIdentifiers(src) or {}) do
        if identifier:sub(1, 8) == 'discord:' then return identifier:sub(9) end
    end
    return '-'
end

local CountryCache = {}

local function extractPlayerIp(src)
    local endpoint = GetPlayerEndpoint(src)
    if not endpoint or endpoint == '' then return nil end
    return endpoint:match('^([^:]+)') or endpoint
end

local function isPrivateIp(ip)
    if not ip then return true end
    return ip:match('^127%.')
        or ip:match('^10%.')
        or ip:match('^192%.168%.')
        or ip:match('^172%.1[6-9]%.')
        or ip:match('^172%.2%d%.')
        or ip:match('^172%.3[0-1]%.')
        or ip == '0.0.0.0'
end

local function queueCountryLookup(ip)
    if not ip or ip == '' or CountryCache[ip] ~= nil then return end
    if isPrivateIp(ip) then
        CountryCache[ip] = 'LOCAL'
        return
    end

    CountryCache[ip] = 'XX'
    PerformHttpRequest(('http://ip-api.com/json/%s?fields=status,countryCode'):format(ip), function(statusCode, body)
        if statusCode ~= 200 or not body then return end
        local data = safeJsonDecode(body)
        if type(data) == 'table' and data.status == 'success' and data.countryCode then
            CountryCache[ip] = tostring(data.countryCode)
        end
    end, 'GET')
end

local function getPlayerCountryCode(src)
    src = tonumber(src)
    if not src then return 'XX' end
    local ip = extractPlayerIp(src)
    if not ip then return 'XX' end
    if CountryCache[ip] == nil then queueCountryLookup(ip) end
    return CountryCache[ip] or 'XX'
end

local function prefetchPlayerCountry(src)
    src = tonumber(src)
    if not src then return end
    queueCountryLookup(extractPlayerIp(src))
end

-----------------------------------------------------------------------------------------------------------------------------------------
-- QBOX HELPERS
-----------------------------------------------------------------------------------------------------------------------------------------

local function getPlayer(src)
    src = tonumber(src)
    if not src then return nil end

    local ok, player = pcall(function()
        return QBX:GetPlayer(src)
    end)
    if ok and player then return player end

    ok, player = pcall(function()
        return exports.qbx_core:GetPlayer(src)
    end)
    if ok and player then return player end

    return nil
end

local function getPlayerData(src)
    local player = getPlayer(src)
    return player and player.PlayerData or nil
end

local function getCitizenId(src)
    local pd = getPlayerData(src)
    return pd and pd.citizenid or nil
end

local function getNameFromCharInfo(charinfo, fallback)
    charinfo = safeJsonDecode(charinfo)
    local first = charinfo.firstname or charinfo.firstName or charinfo.name or ''
    local last = charinfo.lastname or charinfo.lastName or charinfo.surname or ''
    local full = trim(first..' '..last)
    if full ~= '' then return full end
    return fallback or 'Sem nome'
end

local function getCharName(src)
    local pd = getPlayerData(src)
    if not pd then return GetPlayerName(src) or ('ID '..tostring(src)) end
    return getNameFromCharInfo(pd.charinfo or {}, GetPlayerName(src) or ('ID '..tostring(src)))
end

---@param title string
---@param staffSrc number
---@param targetSrc number|nil
---@param action string
local function sendActionWebhook(title, staffSrc, targetSrc, action)
    staffSrc = tonumber(staffSrc)
    targetSrc = tonumber(targetSrc)
    local timestamp = os.date('%d/%m/%Y %H:%M:%S')
    local staffName = staffSrc and getCharName(staffSrc) or '-'
    local staffCitizen = staffSrc and (getCitizenId(staffSrc) or '-') or '-'
    local targetName = targetSrc and getCharName(targetSrc) or '-'
    local targetCitizen = targetSrc and (getCitizenId(targetSrc) or '-') or '-'

    sendWebhook(title, table.concat({
        ('**Data/Hora:** %s'):format(timestamp),
        ('**Executado por:** %s (ID %s | %s)'):format(staffName, staffSrc or '-', staffCitizen),
        ('**Alvo:** %s (ID %s | %s)'):format(targetName, targetSrc or '-', targetCitizen),
        ('**Ação:** %s'):format(action),
    }, '\n'))
end

local function gradeLabel(data)
    if type(data) ~= 'table' then return tostring(data or '-') end
    local grade = data.grade or {}
    if type(grade) == 'table' then
        return tostring(grade.name or grade.label or grade.level or grade.grade or 0)
    end
    return tostring(grade or 0)
end

local function gradeLevelNumber(data)
    if type(data) ~= 'table' then return 0 end
    local grade = data.grade or {}
    if type(grade) == 'table' then
        return tonumber(grade.level or grade.grade or 0) or 0
    end
    return tonumber(grade) or 0
end

local function groupLabel(data)
    if type(data) ~= 'table' then return '-' end
    return tostring(data.label or data.name or '-')
end

local function getSourceByCitizenId(citizenid)
    if not citizenid or citizenid == '' then return nil end
    for _, src in ipairs(GetPlayers()) do
        src = tonumber(src)
        if tostring(getCitizenId(src) or '') == tostring(citizenid) then return src end
    end
    return nil
end

local function getStaffLevel(src)
    src = tonumber(src)
    if not src then return 0, nil, 'Player' end

    local citizenid = getCitizenId(src)
    if citizenid and tostring(citizenid) == tostring(DomaniStaffPanel.OwnerCitizenId or '') then
        return 99, 'owner', 'Owner'
    end

    local bestLevel, bestKey, bestLabel = 0, nil, 'Player'
    local ranks = DomaniStaffPanel.Ranks or {}

    for key, data in pairs(ranks) do
        local level = tonumber(data.level) or 0
        if IsPlayerAceAllowed(src --[[@as string]], key) and level > bestLevel then
            bestLevel = level
            bestKey = key
            bestLabel = data.label or key
        end
    end

    if bestLevel == 0 and IsPlayerAceAllowed(src --[[@as string]], 'admin') then
        return 6, 'ceo', 'CEO'
    end

    return bestLevel, bestKey, bestLabel
end

local function getRequiredLevel(required)
    if type(required) == 'number' then return required end
    if type(required) ~= 'string' then return 999 end

    local permKey = (DomaniStaffPanel.Permissions or {})[required]
    if type(permKey) == 'string' then required = permKey end

    local rank = (DomaniStaffPanel.Ranks or {})[required]
    return rank and tonumber(rank.level or 0) or 999
end

local function hasLevel(src, required)
    local staffLevel = select(1, getStaffLevel(src)) or 0
    return staffLevel >= (tonumber(getRequiredLevel(required)) or 999)
end

local function isStaffActive(src)
    return hasLevel(src, (DomaniStaffPanel.Permissions or {}).openDashboard or 'junior')
end

local function isStaffOptin(src)
    if not isStaffActive(src) then return false end

    local ok, result = pcall(function()
        return exports.qbx_core:IsOptin(src)
    end)

    if ok then return result end
    return true
end

local function getOnlineStaffSources()
    local result = {}
    for _, src in ipairs(GetPlayers()) do
        src = tonumber(src)
        if isStaffActive(src) and isStaffOptin(src) then
            local level, group, label = getStaffLevel(src)
            table.insert(result, { source = src, level = level, group = group, label = label })
        end
    end
    return result
end

local function getPlayerBasic(src)
    src = tonumber(src)
    local pd = getPlayerData(src) or {}
    local job = pd.job or {}
    local gang = pd.gang or {}
    local staffLevel, staffGroup, staffLabel = getStaffLevel(src)
    local citizenid = pd.citizenid or ''

    return {
        id = src,
        source = src,
        citizenid = citizenid,
        name = getCharName(src),
        discord = getDiscordIdentifier(src),
        ping = GetPlayerPing(src),
        country = getPlayerCountryCode(src),
        job = job.name or 'unemployed',
        jobLabel = groupLabel(job),
        jobGrade = gradeLabel(job),
        gang = gang.name or 'none',
        gangLabel = groupLabel(gang),
        gangGrade = gradeLabel(gang),
        staffLevel = staffLevel,
        staffGroup = staffGroup,
        staffLabel = staffLabel,
        hours = '0m'
    }
end

-----------------------------------------------------------------------------------------------------------------------------------------
-- DB BOOTSTRAP / SESSÕES
-----------------------------------------------------------------------------------------------------------------------------------------

local function ensureTables()
    dbExecute([[
        CREATE TABLE IF NOT EXISTS domani_staff_calls_qbox (
            id INT AUTO_INCREMENT PRIMARY KEY,
            requester_source INT DEFAULT NULL,
            requester_citizenid VARCHAR(64) DEFAULT '',
            requester_name VARCHAR(128) DEFAULT '',
            staff_source INT DEFAULT NULL,
            staff_citizenid VARCHAR(64) DEFAULT '',
            staff_name VARCHAR(128) DEFAULT '',
            message TEXT NOT NULL,
            status VARCHAR(24) NOT NULL DEFAULT 'open',
            created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
            accepted_at DATETIME DEFAULT NULL,
            finished_at DATETIME DEFAULT NULL,
            INDEX idx_status (status),
            INDEX idx_staff (staff_citizenid),
            INDEX idx_requester (requester_citizenid)
        )
    ]])

    dbExecute([[
        CREATE TABLE IF NOT EXISTS domani_staff_call_reviews_qbox (
            id INT AUTO_INCREMENT PRIMARY KEY,
            call_id INT NOT NULL,
            requester_citizenid VARCHAR(64) DEFAULT '',
            staff_citizenid VARCHAR(64) DEFAULT '',
            staff_score INT NOT NULL,
            city_score INT NOT NULL,
            created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
            INDEX idx_call (call_id),
            INDEX idx_staff (staff_citizenid)
        )
    ]])

    dbExecute([[
        CREATE TABLE IF NOT EXISTS qbx_dashboard_player_sessions (
            citizenid VARCHAR(64) NOT NULL PRIMARY KEY,
            name VARCHAR(128) DEFAULT '',
            discord VARCHAR(64) DEFAULT '',
            total_seconds INT NOT NULL DEFAULT 0,
            last_login_1 DATETIME NULL,
            last_login_2 DATETIME NULL,
            last_login_3 DATETIME NULL,
            last_session_1 INT NOT NULL DEFAULT 0,
            last_session_2 INT NOT NULL DEFAULT 0,
            last_session_3 INT NOT NULL DEFAULT 0
        )
    ]])

    dbExecute([[
        ALTER TABLE qbx_dashboard_player_sessions
        ADD COLUMN IF NOT EXISTS last_session_1 INT NOT NULL DEFAULT 0,
        ADD COLUMN IF NOT EXISTS last_session_2 INT NOT NULL DEFAULT 0,
        ADD COLUMN IF NOT EXISTS last_session_3 INT NOT NULL DEFAULT 0
    ]])

    dbExecute([[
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
end

local function ensureSession(src)
    src = tonumber(src)
    if not src then return end

    local citizenid = getCitizenId(src)
    if not citizenid or citizenid == '' then return end

    prefetchPlayerCountry(src)

    local name = getCharName(src)
    local discord = getDiscordIdentifier(src)
    PlayerSessions[src] = { citizenid = citizenid, started = now() }

    dbExecute([[
        INSERT INTO qbx_dashboard_player_sessions (citizenid, name, discord, total_seconds, last_login_1, last_session_1)
        VALUES (?, ?, ?, 0, NOW(), 0)
        ON DUPLICATE KEY UPDATE
            name = VALUES(name),
            discord = VALUES(discord),
            last_login_3 = last_login_2,
            last_login_2 = last_login_1,
            last_login_1 = NOW(),
            last_session_3 = last_session_2,
            last_session_2 = last_session_1,
            last_session_1 = 0
    ]], { citizenid, name, discord })
end

local function closeSession(src)
    src = tonumber(src)
    local session = PlayerSessions[src]
    if not session then return end

    local seconds = math.max(0, now() - (session.started or now()))
    dbExecute([[
        UPDATE qbx_dashboard_player_sessions
        SET total_seconds = total_seconds + ?, last_session_1 = ?
        WHERE citizenid = ?
    ]], { seconds, seconds, session.citizenid })

    PlayerSessions[src] = nil
end

local function getCitySeconds(srcOrCitizenid)
    local src = tonumber(srcOrCitizenid)
    local citizenid = nil

    if src and GetPlayerPing(src) > 0 then
        citizenid = getCitizenId(src)
    else
        citizenid = tostring(srcOrCitizenid or '')
    end

    if not citizenid or citizenid == '' then return 0 end

    local row = dbSingle('SELECT total_seconds FROM qbx_dashboard_player_sessions WHERE citizenid = ?', { citizenid })
    local total = row and tonumber(row.total_seconds or 0) or 0
    local onlineSource = getSourceByCitizenId(citizenid)
    local session = onlineSource and PlayerSessions[onlineSource] or nil
    if session then total = total + math.max(0, now() - (session.started or now())) end
    return total
end

-----------------------------------------------------------------------------------------------------------------------------------------
-- ITEMS
-----------------------------------------------------------------------------------------------------------------------------------------

local OxItemCatalogCache = nil

local function isItemBlocked(name)
    for _, blocked in ipairs(DomaniStaffPanel.BlockedSpawnItems or {}) do
        if tostring(blocked):lower() == tostring(name):lower() then return true end
    end
    return false
end

local function categorizeOxItem(name, data)
    name = tostring(name)
    local lower = name:lower()
    local upper = name:upper()

    if lower == 'money' or lower == 'black_money' or lower == 'markedbills' then
        return 'dinheiro'
    end
    if upper:sub(1, 7) == 'WEAPON_' or (type(data) == 'table' and data.weapon) then
        return 'armas'
    end
    if lower:find('^ammo%-') or lower:find('^ammo_') then
        return 'municoes'
    end
    if type(data) == 'table' then
        if data.ammoname and not data.weapon then return 'municoes' end
        local client = data.client
        if client and client.status and (client.status.hunger or client.status.thirst) then
            return 'consumiveis'
        end
        local consume = tonumber(data.consume)
        if consume and consume > 0 then
            return 'consumiveis'
        end
    end
    if lower:find('bandage') or lower:find('med') or lower:find('pill') or lower:find('firstaid') then
        return 'medicina'
    end
    if lower:find('lockpick') or lower:find('repair') or lower:find('kit') or lower:find('tool') then
        return 'materiais'
    end
    return 'outros'
end

local function buildOxItemCatalog()
    if OxItemCatalogCache then return OxItemCatalogCache end

    local defs = {
        armas = { key = 'armas', label = 'Armas', items = {} },
        municoes = { key = 'municoes', label = 'Munições', items = {} },
        consumiveis = { key = 'consumiveis', label = 'Consumíveis', items = {} },
        medicina = { key = 'medicina', label = 'Medicina', items = {} },
        materiais = { key = 'materiais', label = 'Materiais / Ferramentas', items = {} },
        dinheiro = { key = 'dinheiro', label = 'Dinheiro / Valores', items = {} },
        outros = { key = 'outros', label = 'Outros', items = {} },
    }
    local order = { 'armas', 'municoes', 'consumiveis', 'medicina', 'materiais', 'dinheiro', 'outros' }
    local lookup = {}

    if GetResourceState('ox_inventory') == 'started' then
        local ok, allItems = pcall(function()
            return exports.ox_inventory:Items()
        end)

        if ok and type(allItems) == 'table' then
            for name, data in pairs(allItems) do
                if not isItemBlocked(name) then
                    local catKey = categorizeOxItem(name, data)
                    local bucket = defs[catKey] or defs.outros
                    local label = type(data) == 'table' and data.label or name
                    local entry = { item = tostring(name), label = tostring(label) }
                    table.insert(bucket.items, entry)
                    lookup[tostring(name)] = entry
                end
            end
        end
    end

    for _, bucket in pairs(defs) do
        table.sort(bucket.items, function(a, b)
            return tostring(a.label or a.item or ''):lower() < tostring(b.label or b.item or ''):lower()
        end)
    end

    local categories = {}
    for _, key in ipairs(order) do
        if #defs[key].items > 0 then
            table.insert(categories, defs[key])
        end
    end

    OxItemCatalogCache = { categories = categories, lookup = lookup }
    return OxItemCatalogCache
end

local function canUseItemsPanel(src)
    return hasLevel(src, DomaniStaffPanel.ItemsRequiredLevel or 'coo')
end

local function hasUnlimitedItemSpawn(src)
    return hasLevel(src, 'ceo')
end

local function getItemMaxAmount(src)
    if hasUnlimitedItemSpawn(src) then return nil end
    return tonumber(DomaniStaffPanel.ItemMaxAmount) or 500
end

local function getItemCategoriesPublic()
    if DomaniStaffPanel.UseOxInventoryCatalog then
        return buildOxItemCatalog().categories
    end

    local categories = {}

    for _, category in ipairs(DomaniStaffPanel.ItemCategories or {}) do
        local items = {}
        for _, itemInfo in ipairs(category.items or {}) do
            if itemInfo.item and itemInfo.label then
                table.insert(items, {
                    item = tostring(itemInfo.item),
                    label = tostring(itemInfo.label)
                })
            end
        end

        table.insert(categories, {
            key = tostring(category.key or category.label or 'categoria'),
            label = tostring(category.label or category.key or 'Categoria'),
            items = items
        })
    end

    return categories
end

local function getAllowedItemInfo(itemName)
    itemName = tostring(itemName or '')

    if DomaniStaffPanel.UseOxInventoryCatalog then
        local catalog = buildOxItemCatalog()
        local info = catalog.lookup[itemName]
        if info then return info, { label = 'Catálogo ox_inventory', key = 'ox' } end
        return nil, nil
    end

    for _, category in ipairs(DomaniStaffPanel.ItemCategories or {}) do
        for _, itemInfo in ipairs(category.items or {}) do
            if tostring(itemInfo.item) == itemName then return itemInfo, category end
        end
    end
    return nil, nil
end

local function normalizeOxItemName(itemName)
    itemName = tostring(itemName or '')
    local lower = itemName:lower()
    if lower:sub(1, 7) == 'weapon_' then
        return itemName:upper()
    end
    return itemName
end

local function oxItemExists(itemName)
    if GetResourceState('ox_inventory') ~= 'started' then return true end

    local ok, item = pcall(function()
        return exports.ox_inventory:Items(normalizeOxItemName(itemName))
    end)

    if ok and item then return true end
    return false
end

local function resolveTargetSource(inputId)
    if inputId == nil or inputId == '' then
        return nil, 'ID inválido. Use o ID de sessão (F8) ou CitizenID de quem está online.'
    end

    local asNumber = tonumber(inputId)
    if asNumber and asNumber > 0 and GetPlayerPing(asNumber) > 0 then
        local player = getPlayer(asNumber)
        if player then return asNumber end
    end

    local citizenInput = trim(tostring(inputId))
    if citizenInput ~= '' then
        local byCitizen = getSourceByCitizenId(citizenInput)
        if byCitizen then return byCitizen end
    end

    if asNumber and asNumber > 0 then
        return nil, 'Jogador offline ou personagem ainda não carregou. Confira o ID de sessão (F8).'
    end

    return nil, 'Jogador não encontrado online. Use ID de sessão (F8) ou CitizenID.'
end

local function mapOxAddItemError(reason, itemName)
    local messages = {
        invalid_item = ('Item inválido no ox_inventory: %s'):format(itemName),
        invalid_count = 'Quantidade inválida.',
        invalid_inventory = 'Inventário do jogador indisponível. Peça para relogar.',
        inventory_full = 'Inventário cheio ou sem espaço para este item.',
        negative_count = 'Quantidade inválida.',
    }

    return messages[tostring(reason or '')] or ('Não foi possível adicionar o item (%s).'):format(tostring(reason or 'erro desconhecido'))
end

local function tryOxAddItem(targetId, itemName, amount, skipLimits)
    if GetResourceState('ox_inventory') ~= 'started' then return false, 'ox_inventory indisponível.' end

    itemName = normalizeOxItemName(itemName)
    local itemData = exports.ox_inventory:Items(itemName)
    if not itemData then return false, 'invalid_item' end

    if not skipLimits and exports.ox_inventory:CanCarryItem(targetId, itemName, amount) == false then
        return false, 'inventory_full'
    end

    if itemData.weapon or itemData.stack == false then
        local added = 0
        for _ = 1, amount do
            local success, reason = exports.ox_inventory:AddItem(targetId, itemName, 1)
            if success then
                added = added + 1
            else
                if added > 0 then return true, added end
                return false, reason
            end
        end
        return added == amount, added == amount and nil or 'inventory_full'
    end

    return exports.ox_inventory:AddItem(targetId, itemName, amount)
end

local function giveItemToPlayer(staffSrc, targetId, itemName, amount)
    staffSrc = tonumber(staffSrc)

    if not canUseItemsPanel(staffSrc) then
        notify(staffSrc, 'negado', 'A aba Items é permitida apenas para CEO e COO.')
        return
    end

    if not isStaffOptin(staffSrc) then
        notify(staffSrc, 'negado', 'Ative o /modostaff antes de usar o painel.')
        return
    end

    local resolvedTarget, resolveError = resolveTargetSource(targetId)
    if not resolvedTarget then
        notify(staffSrc, 'negado', resolveError or 'Jogador alvo inválido.')
        return
    end
    targetId = resolvedTarget

    itemName = normalizeOxItemName(tostring(itemName or ''))
    amount = math.floor(tonumber(amount) or 0)
    local unlimited = hasUnlimitedItemSpawn(staffSrc)
    local maxAmount = getItemMaxAmount(staffSrc)

    if itemName == '' then notify(staffSrc, 'negado', 'Item inválido.'); return end
    if amount <= 0 then notify(staffSrc, 'negado', 'Quantidade inválida.'); return end
    if maxAmount and amount > maxAmount then
        notify(staffSrc, 'negado', 'Quantidade máxima permitida: '..maxAmount..'.')
        return
    end

    local itemInfo, category = getAllowedItemInfo(itemName)
    if not itemInfo then
        if unlimited then
            local itemData = exports.ox_inventory:Items(itemName)
            if not itemData then
                notify(staffSrc, 'negado', 'Esse item não existe no ox_inventory: '..itemName)
                return
            end
            itemInfo = { item = itemName, label = itemData.label or itemName }
            category = { label = 'CEO', key = 'ceo' }
        else
            notify(staffSrc, 'negado', 'Item fora da allowlist do painel.')
            return
        end
    end

    if not unlimited and DomaniStaffPanel.StrictItemValidation and not oxItemExists(itemName) then
        notify(staffSrc, 'negado', 'Esse item não existe no ox_inventory: '..itemName)
        return
    end

    local added = false
    local failReason = nil

    local success, reason = tryOxAddItem(targetId, itemName, amount, unlimited)
    if success then
        added = true
    else
        failReason = reason
    end

    if not added then
        local player = getPlayer(targetId)
        if player and player.Functions and player.Functions.AddItem then
            local ok, result = pcall(function()
                return player.Functions.AddItem(itemName, amount)
            end)
            added = ok and result ~= false
        end
    end

    if not added then
        notify(staffSrc, 'negado', mapOxAddItemError(failReason, itemName))
        return
    end

    local itemLabel = tostring(itemInfo.label or itemName)
    local categoryLabel = category and tostring(category.label or category.key or '-') or '-'
    notify(staffSrc, 'sucesso', ('%sx %s enviado para %s.'):format(amount, itemLabel, getCharName(targetId)))
    notify(targetId, 'aviso', ('Você recebeu %sx %s da staff.'):format(amount, itemLabel))

    sendActionWebhook(
        'Item gerado no Painel Staff',
        staffSrc,
        targetId,
        ('Gerou %sx %s (%s) | Categoria: %s'):format(amount, itemLabel, itemName, categoryLabel)
    )
end

local function openPlayerInventory(staffSrc, targetId)
    staffSrc = tonumber(staffSrc)

    if not canUseItemsPanel(staffSrc) then
        notify(staffSrc, 'negado', 'Gerenciar inventário é permitido apenas para CEO e COO.')
        return
    end

    if not isStaffOptin(staffSrc) then
        notify(staffSrc, 'negado', 'Ative o /modostaff antes de usar o painel.')
        return
    end

    local resolvedTarget, resolveError = resolveTargetSource(targetId)
    if not resolvedTarget then
        notify(staffSrc, 'negado', resolveError or 'Jogador alvo inválido.')
        return
    end
    targetId = resolvedTarget

    if GetResourceState('ox_inventory') ~= 'started' then
        notify(staffSrc, 'negado', 'ox_inventory não está disponível.')
        return
    end

    StaffOpenPanels[staffSrc] = nil
    InventorySessions[staffSrc] = {
        targetId = targetId,
        targetName = getCharName(targetId),
        targetCitizen = getCitizenId(targetId) or '-',
        openedAt = os.date('%d/%m/%Y %H:%M:%S'),
    }

    TriggerClientEvent('domani_staffpanel:client:prepareOpenInventory', staffSrc, targetId)
end

local function getOxInventory(playerId)
    playerId = tonumber(playerId)
    if not playerId or GetResourceState('ox_inventory') ~= 'started' then return nil end

    local ok, inv = pcall(function()
        return exports.ox_inventory:Inventory(playerId)
    end)

    if ok then return inv end
    return nil
end

local function forceCloseOxInventory(playerId)
    playerId = tonumber(playerId)
    if not playerId or GetPlayerPing(playerId) <= 0 then return end

    TriggerClientEvent('ox_inventory:closeInventory', playerId, true)

    local inv = getOxInventory(playerId)
    if not inv or not inv.closeInventory then return end

    if inv.open then
        inv:closeInventory(true)
    end

    for viewerId in pairs(inv.openedBy or {}) do
        viewerId = tonumber(viewerId)
        if viewerId and viewerId ~= playerId then
            TriggerClientEvent('ox_inventory:closeInventory', viewerId, true)
            local viewerInv = getOxInventory(viewerId)
            if viewerInv and viewerInv.closeInventory then
                viewerInv:closeInventory(true)
            end
        end
    end
end

local function executeOpenPlayerInventory(staffSrc, targetId)
    staffSrc = tonumber(staffSrc)
    targetId = tonumber(targetId)
    if not staffSrc or not targetId then return end

    local session = InventorySessions[staffSrc]
    if not session or session.targetId ~= targetId then return end

    if not canUseItemsPanel(staffSrc) or not isStaffOptin(staffSrc) then
        InventorySessions[staffSrc] = nil
        return
    end

    if staffSrc == targetId then
        InventorySessions[staffSrc] = nil
        notify(staffSrc, 'negado', 'Informe o ID de outro jogador online. Não é possível abrir o próprio inventário por aqui.')
        return
    end

    if GetPlayerPing(targetId) <= 0 or not getPlayer(targetId) then
        InventorySessions[staffSrc] = nil
        notify(staffSrc, 'negado', 'O jogador alvo saiu antes de abrir o inventário.')
        return
    end

    if GetResourceState('ox_inventory') ~= 'started' then
        InventorySessions[staffSrc] = nil
        notify(staffSrc, 'negado', 'ox_inventory não está disponível.')
        return
    end

    if not getOxInventory(staffSrc) then
        InventorySessions[staffSrc] = nil
        notify(staffSrc, 'negado', 'Seu inventário ainda não carregou. Aguarde alguns segundos e tente novamente.')
        return
    end

    if not getOxInventory(targetId) then
        InventorySessions[staffSrc] = nil
        notify(staffSrc, 'negado', 'Inventário do jogador alvo não está carregado. Peça para ele selecionar o personagem ou relogar.')
        return
    end

    forceCloseOxInventory(staffSrc)
    forceCloseOxInventory(targetId)

    CreateThread(function()
        Wait(250)

        if not InventorySessions[staffSrc] or InventorySessions[staffSrc].targetId ~= targetId then return end
        if GetPlayerPing(targetId) <= 0 or not getPlayer(targetId) then
            InventorySessions[staffSrc] = nil
            notify(staffSrc, 'negado', 'O jogador alvo saiu antes de abrir o inventário.')
            return
        end

        local opened = exports.ox_inventory:forceOpenInventory(staffSrc, 'player', targetId)
        if not opened then
            InventorySessions[staffSrc] = nil
            notify(staffSrc, 'negado', 'Não foi possível abrir o inventário. Feche o inventário do jogador alvo (tecla padrão) e tente novamente.')
            return
        end

        sendActionWebhook(
            'Inventário aberto via Painel Staff',
            staffSrc,
            targetId,
            'Abriu o inventário do jogador para gerenciamento'
        )
    end)
end

-----------------------------------------------------------------------------------------------------------------------------------------
-- VEÍCULOS (catálogo + spawn com foto)
-----------------------------------------------------------------------------------------------------------------------------------------

local VehicleCatalogCache = nil

local function canUseVehiclesPanel(src)
    return hasLevel(src, DomaniStaffPanel.VehiclesRequiredLevel or 'senior')
end

local function buildVehicleImageUrl(model)
    local cfg = DomaniStaffPanel.VehicleImage or {}
    if not cfg.enable then return nil end
    local resource = cfg.resource or 'uz_AutoShot'
    local path = cfg.path or 'shots/vehicles'
    local format = cfg.format or 'png'
    return ('https://cfx-nui-%s/%s/%s.%s'):format(resource, path, tostring(model), format)
end

local function buildVehicleCatalog()
    if VehicleCatalogCache then return VehicleCatalogCache end

    local hidden = DomaniStaffPanel.VehicleHiddenCategories or {}
    local labels = DomaniStaffPanel.VehicleCategoryLabels or {}
    local buckets = {}

    local ok, allVehicles = pcall(function()
        return exports.qbx_core:GetVehiclesByName()
    end)

    if ok and type(allVehicles) == 'table' then
        for model, data in pairs(allVehicles) do
            if type(data) == 'table' then
                local category = tostring(data.category or 'outros')
                if not hidden[category] then
                    if not buckets[category] then
                        buckets[category] = {
                            key = category,
                            label = labels[category] or (category:sub(1, 1):upper()..category:sub(2)),
                            items = {},
                        }
                    end

                    local brand = trim(tostring(data.brand or ''))
                    local vname = trim(tostring(data.name or model))
                    local label = trim((brand ~= '' and (brand..' ') or '')..vname)
                    if label == '' then label = tostring(model) end

                    table.insert(buckets[category].items, {
                        model = tostring(data.model or model),
                        label = label,
                        image = buildVehicleImageUrl(data.model or model),
                    })
                end
            end
        end
    end

    for _, bucket in pairs(buckets) do
        table.sort(bucket.items, function(a, b)
            return tostring(a.label):lower() < tostring(b.label):lower()
        end)
    end

    local orderIndex = {}
    for i, key in ipairs(DomaniStaffPanel.VehicleCategoryOrder or {}) do
        orderIndex[key] = i
    end

    local categories = {}
    for _, bucket in pairs(buckets) do
        if #bucket.items > 0 then table.insert(categories, bucket) end
    end

    table.sort(categories, function(a, b)
        local ia = orderIndex[a.key] or 999
        local ib = orderIndex[b.key] or 999
        if ia == ib then return tostring(a.label):lower() < tostring(b.label):lower() end
        return ia < ib
    end)

    VehicleCatalogCache = categories
    return VehicleCatalogCache
end

local function sendVehicleCatalog(src)
    src = tonumber(src)
    if not src or not StaffOpenPanels[src] then return end
    if not canUseVehiclesPanel(src) or not isStaffOptin(src) then return end

    TriggerClientEvent('domani_staffpanel:client:vehicleCatalog', src, buildVehicleCatalog())
end

-----------------------------------------------------------------------------------------------------------------------------------------
-- GRUPOS
-----------------------------------------------------------------------------------------------------------------------------------------

local function getGroupKey(group)
    return tostring(group.source or 'job')..':'..tostring(group.name or group.label or 'grupo')
end

local function getTotalMembers(group)
    if group.source == 'staff' then return 0 end
    if not DomaniStaffPanel.UseDatabaseTotalMembers then return 0 end

    local playersTable = DomaniStaffPanel.PlayersTable or 'players'
    if not tableExists(playersTable) then return 0 end

    local column = group.source == 'gang' and 'gang' or 'job'
    if not tableHasColumn(playersTable, column) then return 0 end

    local query = ('SELECT COUNT(*) as count FROM `%s` WHERE JSON_UNQUOTE(JSON_EXTRACT(`%s`, "$.name")) = ?'):format(playersTable, column)
    local row = dbSingle(query, { group.name })
    return row and tonumber(row.count or 0) or 0
end

local function buildAdministrationGroup()
    local members = {}

    for _, src in ipairs(GetPlayers()) do
        src = tonumber(src)
        if src and isStaffActive(src) then
            local info = getPlayerBasic(src)
            local inService = isStaffOptin(src)

            table.insert(members, {
                id = src,
                source = src,
                citizenid = info.citizenid,
                name = info.name,
                rank = info.staffLabel or 'Staff',
                gradeLevel = tonumber(info.staffLevel or 0) or 0,
                staffStatus = inService and 'Em serviço' or 'Paisana',
                level = tonumber(info.staffLevel or 0) or 0,
                group = 'administration',
                country = info.country or getPlayerCountryCode(src),
                hours = formatSeconds(getCitySeconds(src)),
                hoursShort = formatHoursShort(getCitySeconds(src)),
                discord = info.discord,
                jobLabel = info.jobLabel or info.job or '-',
            })
        end
    end

    table.sort(members, function(a, b)
        if a.level == b.level then return tostring(a.name) < tostring(b.name) end
        return a.level > b.level
    end)

    return {
        key = 'staff:administration',
        label = DomaniStaffPanel.AdministrationGroupLabel or 'Administração',
        kind = 'staff',
        source = 'staff',
        name = 'administration',
        online = #members,
        total = 0,
        members = members,
    }
end

local function buildGroupsData()
    local groupsData = { buildAdministrationGroup() }
    local indexByKey = { [groupsData[1].key] = groupsData[1] }

    for _, group in ipairs(DomaniStaffPanel.Groups or {}) do
        local key = getGroupKey(group)
        local entry = {
            key = key,
            label = group.label or group.name,
            kind = group.type or group.source or 'Grupo',
            source = group.source or 'job',
            name = group.name,
            online = 0,
            total = getTotalMembers(group),
            members = {}
        }
        indexByKey[key] = entry
        table.insert(groupsData, entry)
    end

    for _, src in ipairs(GetPlayers()) do
        src = tonumber(src)
        local info = getPlayerBasic(src)
        info.hours = formatSeconds(getCitySeconds(src))

        for _, group in ipairs(DomaniStaffPanel.Groups or {}) do
            local match = false
            local rank = '-'
            local gradeLevel = 0
            local pd = getPlayerData(src) or {}

            if group.source == 'gang' and info.gang == group.name then
                match = true
                rank = info.gangGrade
                gradeLevel = gradeLevelNumber(pd.gang)
            elseif (group.source == 'job' or not group.source) and info.job == group.name then
                match = true
                rank = info.jobGrade
                gradeLevel = gradeLevelNumber(pd.job)
            end

            if match then
                local entry = indexByKey[getGroupKey(group)]
                if entry then
                    local citySeconds = getCitySeconds(src)
                    table.insert(entry.members, {
                        id = src,
                        source = src,
                        citizenid = info.citizenid,
                        name = info.name,
                        rank = rank,
                        gradeLevel = gradeLevel,
                        level = gradeLevel,
                        group = group.name,
                        country = info.country or getPlayerCountryCode(src),
                        hours = formatSeconds(citySeconds),
                        hoursShort = formatHoursShort(citySeconds),
                        discord = info.discord
                    })
                    entry.online = entry.online + 1
                end
            end
        end
    end

    for _, entry in ipairs(groupsData) do
        if entry.kind == 'staff' or entry.source == 'staff' then
            -- Staff: maior staffLevel primeiro (CEO acima de Junior)
            table.sort(entry.members, function(a, b)
                if a.level == b.level then return tostring(a.name) < tostring(b.name) end
                return a.level > b.level
            end)
        else
            -- Job/gang: maior grade.level primeiro (Chefe/Líder no topo — ver jobs.lua / gangs.lua)
            table.sort(entry.members, function(a, b)
                if a.gradeLevel == b.gradeLevel then return tostring(a.name) < tostring(b.name) end
                return a.gradeLevel > b.gradeLevel
            end)
        end
    end

    table.sort(groupsData, function(a, b)
        if a.source == 'staff' and b.source ~= 'staff' then return true end
        if b.source == 'staff' and a.source ~= 'staff' then return false end
        if a.online == b.online then return tostring(a.label) < tostring(b.label) end
        return a.online > b.online
    end)

    return groupsData
end

-----------------------------------------------------------------------------------------------------------------------------------------
-- RETENÇÃO / ECONOMIA / GESTÃO
-----------------------------------------------------------------------------------------------------------------------------------------

local function getPlayersTableRows(limit)
    local playersTable = DomaniStaffPanel.PlayersTable or 'players'
    if not tableExists(playersTable) then return {} end

    local columns = { 'citizenid' }
    for _, column in ipairs({ 'charinfo', 'money', 'job', 'gang', 'inventory', 'last_updated', 'name' }) do
        if tableHasColumn(playersTable, column) then table.insert(columns, ('`%s`'):format(column)) end
    end

    local query = ('SELECT %s FROM `%s` LIMIT %s'):format(table.concat(columns, ', '), playersTable, tonumber(limit) or 5000)
    return dbFetch(query, {})
end

local function buildPlayerRowMap(rows)
    local map = {}
    for _, row in ipairs(rows or {}) do
        if row.citizenid then map[tostring(row.citizenid)] = row end
    end
    return map
end

local function getNameFromDbRow(row)
    if not row then return '-' end
    return getNameFromCharInfo(row.charinfo or {}, row.name or row.citizenid or '-')
end

local function getJobFromRow(row)
    row = row or {}
    local job = safeJsonDecode(row.job)
    local gang = safeJsonDecode(row.gang)
    return job, gang
end

local function getInventoryItemAmount(inventory, itemName)
    local decoded = safeJsonDecode(inventory)
    itemName = tostring(itemName or '')
    local total = 0

    if type(decoded) ~= 'table' then return 0 end

    for _, item in pairs(decoded) do
        if type(item) == 'table' then
            local name = item.name or item.item or item[1]
            if tostring(name or '') == itemName then
                total = total + tonumber(item.count or item.amount or item[2] or 0)
            end
        end
    end

    return total
end

local function countOxItem(owner, itemName)
    if GetResourceState('ox_inventory') ~= 'started' then return 0 end

    local ok, count = pcall(function()
        return exports.ox_inventory:Search(owner, 'count', itemName)
    end)

    if not ok then return 0 end
    if type(count) == 'number' then return count end
    if type(count) == 'table' then return tonumber(count[itemName] or count[tostring(itemName)] or 0) or 0 end
    return 0
end

local function getDirtyMoneyAmount(citizenid, onlineSource, inventoryJson)
    local dirtyItem = DomaniStaffPanel.DirtyMoneyItem or 'black_money'

    if onlineSource then
        return countOxItem(onlineSource, dirtyItem)
    end

    local total = countOxItem(citizenid, dirtyItem)
    if total <= 0 then
        total = getInventoryItemAmount(inventoryJson, dirtyItem)
    end
    return total
end

local function buildRetentionData()
    local maxSeconds = (tonumber(DomaniStaffPanel.RetentionMaxHours) or 10) * 3600
    local rows = getPlayersTableRows(10000)
    local playerMap = buildPlayerRowMap(rows)
    local totalPlayers = #rows

    local sessions = dbFetch([[
        SELECT citizenid, name, discord, total_seconds,
            last_login_1, last_login_2, last_login_3,
            last_session_1, last_session_2, last_session_3
        FROM qbx_dashboard_player_sessions
        ORDER BY total_seconds ASC, last_login_1 DESC
        LIMIT 500
    ]], {})

    local retainedPlayers = 0
    local under10h = 0
    local hiredUnder10h = 0
    local withoutJobUnder10h = 0
    local players = {}

    for _, session in ipairs(sessions) do
        local seconds = tonumber(session.total_seconds or 0) or 0
        local onlineSource = getSourceByCitizenId(session.citizenid)
        if onlineSource and PlayerSessions[onlineSource] then
            seconds = seconds + math.max(0, now() - (PlayerSessions[onlineSource].started or now()))
        end

        if seconds >= maxSeconds then retainedPlayers = retainedPlayers + 1 else under10h = under10h + 1 end

        if seconds < maxSeconds then
            local row = playerMap[tostring(session.citizenid)]
            local job = {}
            local org = 'Desempregado'
            local rank = '-'
            local hired = false

            if onlineSource then
                local basic = getPlayerBasic(onlineSource)
                org = basic.jobLabel or basic.job or 'Desempregado'
                rank = basic.jobGrade or '-'
                hired = basic.job and basic.job ~= 'unemployed' and basic.job ~= 'desempregado'
            elseif row then
                job = safeJsonDecode(row.job)
                org = job.label or job.name or 'Desempregado'
                rank = gradeLabel(job)
                hired = job.name and job.name ~= 'unemployed' and job.name ~= 'desempregado'
            end

            if hired then hiredUnder10h = hiredUnder10h + 1 else withoutJobUnder10h = withoutJobUnder10h + 1 end

            local risk = 'baixo'
            if seconds < 1800 then risk = 'alto' elseif seconds < 7200 then risk = 'medio' end

            local lastSessionSeconds = tonumber(session.last_session_1 or 0) or 0
            if onlineSource and PlayerSessions[onlineSource] then
                lastSessionSeconds = math.max(0, now() - (PlayerSessions[onlineSource].started or now()))
            end

            local function sessionDuration(value)
                local secs = tonumber(value or 0) or 0
                return secs > 0 and formatSeconds(secs) or '-'
            end

            table.insert(players, {
                id = onlineSource or session.citizenid,
                citizenid = session.citizenid,
                name = onlineSource and getCharName(onlineSource) or (session.name ~= '' and session.name or getNameFromDbRow(row)),
                hours = formatSeconds(seconds),
                lastLogin = lastSessionSeconds > 0 and formatSeconds(lastSessionSeconds) or (onlineSource and formatSeconds(lastSessionSeconds) or '-'),
                hired = hired,
                org = org,
                rank = rank,
                discord = session.discord ~= '' and session.discord or '-',
                risk = risk,
                lastLogins = {
                    { login = formatDateTime(session.last_login_1), duration = formatSeconds(lastSessionSeconds) },
                    { login = formatDateTime(session.last_login_2), duration = sessionDuration(session.last_session_2) },
                    { login = formatDateTime(session.last_login_3), duration = sessionDuration(session.last_session_3) }
                }
            })
        end
    end

    local onlinePlayers = #GetPlayers()
    local onlinePercent = totalPlayers > 0 and math.floor((onlinePlayers / totalPlayers) * 100) or 0
    local retentionPercent = (retainedPlayers + under10h) > 0 and math.floor((retainedPlayers / (retainedPlayers + under10h)) * 100) or 0

    return {
        stats = {
            onlinePlayers = onlinePlayers,
            totalPlayers = totalPlayers,
            onlinePercent = onlinePercent,
            retentionPercent = retentionPercent,
            retainedPlayers = retainedPlayers,
            under10h = under10h,
            hiredUnder10h = hiredUnder10h,
            withoutJobUnder10h = withoutJobUnder10h
        },
        players = players
    }
end

local function getMoneyFromDecoded(decoded)
    decoded = safeJsonDecode(decoded)
    local wallet = tonumber(decoded.cash or decoded.wallet or decoded.money or decoded.hand or 0) or 0
    local bank = tonumber(decoded.bank or decoded.bank_money or 0) or 0
    local dirty = tonumber(decoded.dirty or decoded.black_money or decoded.dinheirosujo or 0) or 0
    return wallet, bank, dirty
end

local function buildEconomyData()
    local rows = getPlayersTableRows(10000)
    local onlineByCitizen = {}
    for _, src in ipairs(GetPlayers()) do
        src = tonumber(src)
        local citizenid = getCitizenId(src)
        if citizenid then onlineByCitizen[tostring(citizenid)] = src end
    end

    local players = {}
    local orgs = {}
    local totalMoney, dirtyTotal = 0, 0

    for _, row in ipairs(rows) do
        local citizenid = tostring(row.citizenid or '')
        local onlineSource = onlineByCitizen[citizenid]
        local name = getNameFromDbRow(row)
        local wallet, bank, dirty = getMoneyFromDecoded(row.money)
        local job, gang = getJobFromRow(row)
        local organization = job.label or job.name or 'Desempregado'
        local orgKey = job.name or 'unemployed'
        local orgRank = gradeLabel(job)

        if onlineSource then
            local pd = getPlayerData(onlineSource) or {}
            name = getCharName(onlineSource)
            if pd.money then wallet, bank = getMoneyFromDecoded(pd.money) end
            if pd.job then
                organization = groupLabel(pd.job)
                orgKey = pd.job.name or orgKey
                orgRank = gradeLabel(pd.job)
            end
        end

        dirty = getDirtyMoneyAmount(citizenid, onlineSource, row.inventory)
        local total = wallet + bank + dirty
        totalMoney = totalMoney + total
        dirtyTotal = dirtyTotal + dirty

        local contracted = orgKey and orgKey ~= 'unemployed' and orgKey ~= 'desempregado' and orgKey ~= 'none'
        local playerPayload = {
            position = 0,
            id = onlineSource or citizenid,
            citizenid = citizenid,
            name = name,
            organization = organization,
            orgKey = orgKey,
            orgRank = orgRank,
            contracted = contracted,
            wallet = wallet,
            bank = bank,
            dirty = dirty,
            total = total,
            lastLogin = formatDateTime(row.last_updated),
            online = onlineSource ~= nil,
            alert = total >= 1000000 and 'high' or (total >= 250000 and 'mid' or 'normal')
        }

        table.insert(players, playerPayload)

        if contracted then
            if not orgs[orgKey] then
                orgs[orgKey] = { key = orgKey, name = organization, members = 0, wallet = 0, bank = 0, dirty = 0, total = 0, richestName = '-', richestId = nil, richestTotal = -1 }
            end
            local org = orgs[orgKey]
            org.members = org.members + 1
            org.wallet = org.wallet + wallet
            org.bank = org.bank + bank
            org.dirty = org.dirty + dirty
            org.total = org.total + total
            if total > org.richestTotal then
                org.richestTotal = total
                org.richestName = name
                org.richestId = onlineSource or citizenid
            end
        end
    end

    table.sort(players, function(a, b) return (a.total or 0) > (b.total or 0) end)
    local limit = tonumber(DomaniStaffPanel.EconomyLimit) or 100
    local limitedPlayers = {}
    for i = 1, math.min(limit, #players) do
        players[i].position = i
        table.insert(limitedPlayers, players[i])
    end

    local orgList = {}
    for _, org in pairs(orgs) do
        org.average = org.members > 0 and math.floor(org.total / org.members) or 0
        table.insert(orgList, org)
    end
    table.sort(orgList, function(a, b) return (a.total or 0) > (b.total or 0) end)
    for index, org in ipairs(orgList) do org.position = index end

    local orgLimit = tonumber(DomaniStaffPanel.EconomyOrgLimit) or 100
    local limitedOrgs = {}
    for i = 1, math.min(orgLimit, #orgList) do table.insert(limitedOrgs, orgList[i]) end

    local richest = limitedPlayers[1]

    return {
        stats = {
            totalMoney = totalMoney,
            playersCount = #rows,
            averageMoney = #rows > 0 and math.floor(totalMoney / #rows) or 0,
            organizationsCount = #orgList,
            dirtyTotal = dirtyTotal,
            richestName = richest and richest.name or '-',
            richestTotal = richest and richest.total or 0
        },
        players = limitedPlayers,
        organizations = limitedOrgs
    }
end

local function getStaffCallStats(citizenid)
    local stats = dbSingle([[
        SELECT COUNT(*) as calls,
               ROUND(AVG(TIMESTAMPDIFF(SECOND, accepted_at, finished_at)), 0) as avg_service
        FROM domani_staff_calls_qbox
        WHERE staff_citizenid = ? AND status = 'finished'
    ]], { citizenid }) or {}

    local reviews = dbSingle([[
        SELECT ROUND(AVG(staff_score), 2) as avg_staff_score,
               ROUND(AVG(city_score), 2) as avg_city_score
        FROM domani_staff_call_reviews_qbox
        WHERE staff_citizenid = ?
    ]], { citizenid }) or {}

    local lastCalls = dbFetch([[
        SELECT id, requester_source, requester_name, finished_at
        FROM domani_staff_calls_qbox
        WHERE staff_citizenid = ? AND status = 'finished'
        ORDER BY finished_at DESC
        LIMIT 5
    ]], { citizenid }) or {}

    local publicLast = {}
    for _, call in ipairs(lastCalls) do
        table.insert(publicLast, {
            id = call.id,
            requesterId = call.requester_source,
            requesterName = call.requester_name,
            finishedAt = formatDateTime(call.finished_at)
        })
    end

    return {
        calls = tonumber(stats.calls or 0) or 0,
        avgStaffScore = reviews.avg_staff_score,
        avgCityScore = reviews.avg_city_score,
        avgService = formatSeconds(tonumber(stats.avg_service or 0) or 0),
        avgResponse = '0m',
        lastCalls = publicLast
    }
end

local function buildStaffManagementData()
    local staff = {}
    local seen = {}

    for _, src in ipairs(GetPlayers()) do
        src = tonumber(src)
        if isStaffActive(src) then
            local citizenid = getCitizenId(src) or tostring(src)
            local level, group, label = getStaffLevel(src)
            local stats = getStaffCallStats(citizenid)
            local pd = getPlayerData(src) or {}
            local job = pd.job or {}
            local wallet, bank = getMoneyFromDecoded(pd.money or {})
            local dirty = countOxItem(src, DomaniStaffPanel.DirtyMoneyItem or 'black_money')
            local total = wallet + bank + dirty
            local sessionRow = dbSingle('SELECT last_login_1 FROM qbx_dashboard_player_sessions WHERE citizenid = ?', { citizenid }) or {}

            table.insert(staff, {
                id = src,
                citizenid = citizenid,
                name = getCharName(src),
                discord = getDiscordIdentifier(src),
                staffRole = label,
                staffGroup = group,
                staffLevel = level,
                status = 'ativo',
                cityHours = formatSeconds(getCitySeconds(src)),
                lastLogin = formatDateTime(sessionRow.last_login_1),
                organization = groupLabel(job),
                orgRank = gradeLabel(job),
                patrimony = total,
                wallet = wallet,
                bank = bank,
                dirty = dirty,
                roleTime = 'Online agora',
                roleStartedAt = '-',
                calls = stats.calls,
                avgStaffScore = stats.avgStaffScore,
                avgCityScore = stats.avgCityScore,
                avgResponse = stats.avgResponse,
                avgService = stats.avgService,
                advs = 0,
                bans = 0,
                lastCalls = stats.lastCalls
            })
            seen[citizenid] = true
        end
    end

    local historic = dbFetch([[
        SELECT staff_citizenid, MAX(staff_name) as staff_name, COUNT(*) as calls
        FROM domani_staff_calls_qbox
        WHERE staff_citizenid IS NOT NULL AND staff_citizenid != ''
        GROUP BY staff_citizenid
        ORDER BY calls DESC
        LIMIT 100
    ]], {})

    for _, row in ipairs(historic) do
        local citizenid = tostring(row.staff_citizenid or '')
        if citizenid ~= '' and not seen[citizenid] then
            local stats = getStaffCallStats(citizenid)
            table.insert(staff, {
                id = citizenid,
                citizenid = citizenid,
                name = row.staff_name or citizenid,
                discord = '-',
                staffRole = 'Histórico',
                status = 'offline',
                cityHours = formatSeconds(getCitySeconds(citizenid)),
                lastLogin = '-',
                organization = '-',
                orgRank = '-',
                patrimony = 0,
                wallet = 0,
                bank = 0,
                dirty = 0,
                roleTime = 'Histórico de atendimento',
                roleStartedAt = '-',
                calls = stats.calls,
                avgStaffScore = stats.avgStaffScore,
                avgCityScore = stats.avgCityScore,
                avgResponse = stats.avgResponse,
                avgService = stats.avgService,
                advs = 0,
                bans = 0,
                lastCalls = stats.lastCalls
            })
        end
    end

    table.sort(staff, function(a, b)
        if a.status == b.status then return tostring(a.name) < tostring(b.name) end
        return a.status == 'ativo'
    end)

    local totalCallsRow = dbSingle("SELECT COUNT(*) as count FROM domani_staff_calls_qbox WHERE status = 'finished'", {}) or {}
    local avgRows = dbSingle('SELECT ROUND(AVG(staff_score),2) as staff_score, ROUND(AVG(city_score),2) as city_score FROM domani_staff_call_reviews_qbox', {}) or {}

    return {
        stats = {
            totalStaff = #staff,
            onlineStaff = #getOnlineStaffSources(),
            activeStaff = #staff,
            totalCalls = tonumber(totalCallsRow.count or 0) or 0,
            avgStaffScore = avgRows.staff_score or '-',
            avgCityScore = avgRows.city_score or '-',
            totalAdvs = 0,
            totalBans = 0
        },
        staff = staff
    }
end

-----------------------------------------------------------------------------------------------------------------------------------------
-- DASHBOARD
-----------------------------------------------------------------------------------------------------------------------------------------

local function getCityMoneyTotals()
    local rows = getPlayersTableRows(10000)
    local onlineByCitizen = {}

    for _, src in ipairs(GetPlayers()) do
        src = tonumber(src)
        local citizenid = getCitizenId(src)
        if citizenid then onlineByCitizen[tostring(citizenid)] = src end
    end

    local totalCash, totalBank = 0, 0

    for _, row in ipairs(rows) do
        local wallet, bank = getMoneyFromDecoded(row.money)
        local onlineSource = onlineByCitizen[tostring(row.citizenid or '')]

        if onlineSource then
            local pd = getPlayerData(onlineSource) or {}
            if pd.money then wallet, bank = getMoneyFromDecoded(pd.money) end
        end

        totalCash = totalCash + wallet
        totalBank = totalBank + bank
    end

    return totalCash, totalBank, #rows
end

local function recordDashboardSnapshot()
    local online = #GetPlayers()
    local cash, bank = getCityMoneyTotals()
    dbInsert(
        [[INSERT INTO domani_dashboard_snapshots (snapshot_type, metrics_json)
          VALUES ('city', ?)]],
        { json.encode({ online_players = online, total_cash = cash, total_bank = bank }) }
    )

    local groupsData = buildGroupsData()
    for _, group in ipairs(groupsData) do
        local orgType = group.source == 'gang' and 'gang' or 'job'
        dbInsert(
            [[INSERT INTO domani_dashboard_snapshots (snapshot_type, org_type, org_key, org_label, metrics_json)
              VALUES ('org', ?, ?, ?, ?)]],
            {
                orgType,
                group.name or group.key,
                group.label or group.name,
                json.encode({ online_count = group.online or 0 }),
            }
        )
    end
end

local function buildDashboardData()
    local groupsData = buildGroupsData()
    local onlinePlayers = #GetPlayers()
    local totalCash, totalBank, totalPlayers = getCityMoneyTotals()
    local totalMoney = totalCash + totalBank

    local totalJobs, activeJobs, totalGangs, activeGangs = 0, 0, 0, 0
    local jobsList, gangsList = {}, {}

    for _, group in ipairs(groupsData) do
        if group.source == 'staff' then goto continue_dashboard_group end

        local entry = {
            key = group.name or group.key,
            label = group.label or group.name,
            online = group.online or 0,
            total = group.total or 0,
            type = group.kind or group.source,
        }

        if group.source == 'gang' then
            totalGangs = totalGangs + 1
            if entry.online > 0 then activeGangs = activeGangs + 1 end
            table.insert(gangsList, entry)
        else
            if group.name ~= 'unemployed' and group.name ~= 'desempregado' then
                totalJobs = totalJobs + 1
                if entry.online > 0 then activeJobs = activeJobs + 1 end
            end
            table.insert(jobsList, entry)
        end

        ::continue_dashboard_group::
    end

    table.sort(jobsList, function(a, b)
        if a.online == b.online then return a.label < b.label end
        return a.online > b.online
    end)
    table.sort(gangsList, function(a, b)
        if a.online == b.online then return a.label < b.label end
        return a.online > b.online
    end)

    local peakHours = tonumber(DomaniStaffPanel.DashboardPeakHours) or 24
    local rankingDays = tonumber(DomaniStaffPanel.DashboardOrgRankingDays) or 7

    local peakRows = dbFetch(([[
        SELECT
            CAST(JSON_UNQUOTE(JSON_EXTRACT(metrics_json, '$.online_players')) AS UNSIGNED) AS online_players,
            CAST(JSON_UNQUOTE(JSON_EXTRACT(metrics_json, '$.total_cash')) AS UNSIGNED) AS total_cash,
            CAST(JSON_UNQUOTE(JSON_EXTRACT(metrics_json, '$.total_bank')) AS UNSIGNED) AS total_bank,
            recorded_at
        FROM domani_dashboard_snapshots
        WHERE snapshot_type = 'city' AND recorded_at >= DATE_SUB(NOW(), INTERVAL %d HOUR)
        ORDER BY recorded_at ASC
        LIMIT 200
    ]]):format(peakHours), {}) or {}

    local peakTimeline = {}
    local peakToday, peakAllTime = onlinePlayers, onlinePlayers

    for _, row in ipairs(peakRows) do
        local value = tonumber(row.online_players or 0) or 0
        peakToday = math.max(peakToday, value)
        table.insert(peakTimeline, {
            value = value,
            label = formatDateTime(row.recorded_at),
            timestamp = row.recorded_at,
        })
    end

    if #peakTimeline == 0 then
        table.insert(peakTimeline, {
            value = onlinePlayers,
            label = os.date('%d/%m %H:%M'),
            timestamp = os.date('%Y-%m-%d %H:%M:%S'),
        })
    end

    local allTimePeak = dbSingle([[
        SELECT MAX(CAST(JSON_UNQUOTE(JSON_EXTRACT(metrics_json, '$.online_players')) AS UNSIGNED)) AS peak
        FROM domani_dashboard_snapshots WHERE snapshot_type = 'city'
    ]], {}) or {}
    peakAllTime = math.max(onlinePlayers, tonumber(allTimePeak.peak or 0) or 0)

    local rankingRows = dbFetch(([[
        SELECT org_type, org_key, MAX(org_label) AS org_label,
            ROUND(AVG(CAST(JSON_UNQUOTE(JSON_EXTRACT(metrics_json, '$.online_count')) AS UNSIGNED)), 1) AS avg_online,
            MAX(CAST(JSON_UNQUOTE(JSON_EXTRACT(metrics_json, '$.online_count')) AS UNSIGNED)) AS peak_online
        FROM domani_dashboard_snapshots
        WHERE snapshot_type = 'org' AND recorded_at >= DATE_SUB(NOW(), INTERVAL %d DAY)
        GROUP BY org_type, org_key
        ORDER BY avg_online DESC
        LIMIT 30
    ]]):format(rankingDays), {}) or {}

    local orgRankingJobs, orgRankingGangs = {}, {}

    for _, row in ipairs(rankingRows) do
        local payload = {
            key = row.org_key,
            label = row.org_label or row.org_key,
            avgDailyOnline = tonumber(row.avg_online or 0) or 0,
            peakOnline = tonumber(row.peak_online or 0) or 0,
        }

        if row.org_type == 'gang' then
            table.insert(orgRankingGangs, payload)
        else
            table.insert(orgRankingJobs, payload)
        end
    end

    local cashPercent = totalMoney > 0 and math.floor((totalCash / totalMoney) * 100) or 0
    local bankPercent = totalMoney > 0 and (100 - cashPercent) or 0

    local openCalls, onlineStaffCount = 0, #getOnlineStaffSources()
    for _, call in pairs(Calls) do
        if call.status == 'open' then openCalls = openCalls + 1 end
    end

    return {
        stats = {
            onlinePlayers = onlinePlayers,
            totalPlayers = totalPlayers,
            totalJobs = totalJobs,
            activeJobs = activeJobs,
            totalGangs = totalGangs,
            activeGangs = activeGangs,
            totalCash = totalCash,
            totalBank = totalBank,
            totalMoney = totalMoney,
            cashPercent = cashPercent,
            bankPercent = bankPercent,
            peakToday = peakToday,
            peakAllTime = peakAllTime,
            openCalls = openCalls,
            onlineStaff = onlineStaffCount,
        },
        jobs = jobsList,
        gangs = gangsList,
        peakTimeline = peakTimeline,
        orgRanking = {
            jobs = orgRankingJobs,
            gangs = orgRankingGangs,
        },
    }
end

-----------------------------------------------------------------------------------------------------------------------------------------
-- CHAMADOS / PAYLOAD PAINEL
-----------------------------------------------------------------------------------------------------------------------------------------

local function loadCallsFromDatabase()
    local rows = dbFetch("SELECT * FROM domani_staff_calls_qbox WHERE status IN ('open', 'accepted') ORDER BY id ASC", {})

    for _, row in ipairs(rows or {}) do
        local id = tonumber(row.id)
        if id then
            CallCounter = math.max(CallCounter, id)
            Calls[id] = {
                id = id,
                db_id = id,
                requester_source = tonumber(row.requester_source),
                requester_citizenid = row.requester_citizenid or '',
                requester_name = row.requester_name or '',
                staff_source = tonumber(row.staff_source),
                staff_citizenid = row.staff_citizenid or '',
                staff_name = row.staff_name,
                message = row.message or '',
                status = row.status,
                created_at = formatDateTime(row.created_at),
                accepted_at = formatDateTime(row.accepted_at),
            }
        end
    end

    local maxRow = dbSingle('SELECT MAX(id) as max_id FROM domani_staff_calls_qbox', {})
    local maxId = maxRow and tonumber(maxRow.max_id)
    if maxId then
        CallCounter = math.max(CallCounter, maxId)
    end
end

local function getCallPublic(call)
    return {
        id = call.id,
        requester_id = call.requester_source,
        requester_citizenid = call.requester_citizenid,
        requester_name = call.requester_name,
        message = call.message,
        status = call.status,
        staff_id = call.staff_source,
        staff_name = call.staff_name,
        created_at = call.created_at,
        accepted_at = call.accepted_at
    }
end

local function getOpenCallsList()
    local list = {}
    for _, call in pairs(Calls) do
        if call.status == 'open' or call.status == 'accepted' then
            table.insert(list, getCallPublic(call))
        end
    end
    table.sort(list, function(a, b) return (a.id or 0) < (b.id or 0) end)
    return list
end

local function getStats()
    local open, accepted = 0, 0
    for _, call in pairs(Calls) do
        if call.status == 'open' then open = open + 1 end
        if call.status == 'accepted' then accepted = accepted + 1 end
    end

    return {
        openCalls = open,
        acceptedCalls = accepted,
        onlineStaff = #getOnlineStaffSources()
    }
end

local function sendPanelData(src)
    src = tonumber(src)
    if not src or not StaffOpenPanels[src] then return end
    if not isStaffActive(src) or not isStaffOptin(src) then
        StaffOpenPanels[src] = nil
        return
    end

    local level, group, label = getStaffLevel(src)
    local perms = DomaniStaffPanel.Permissions or {}
    local canRetention = hasLevel(src, perms.retention or 'pleno')
    local canItems = canUseItemsPanel(src)
    local canVehicles = canUseVehiclesPanel(src)
    local canManagement = hasLevel(src, perms.staffManagement or 'senior')
    local canEconomy = hasLevel(src, perms.economy or DomaniStaffPanel.EconomyRequiredLevel or 'senior')
    local canSpec = hasLevel(src, perms.spectate or 'senior')

    local dashboardData = {
        stats = {},
        jobs = {},
        gangs = {},
        peakTimeline = {},
        orgRanking = { jobs = {}, gangs = {} },
    }
    local dashboardOk, dashboardResult = pcall(function()
        return getCachedPanelData('dashboard', buildDashboardData)
    end)
    if dashboardOk and type(dashboardResult) == 'table' then
        dashboardData = dashboardResult
    else
        print(('[domani_staffpanel] buildDashboardData falhou: %s'):format(tostring(dashboardResult)))
    end

    local payload = {
        type = 'panelData',
        staff = {
            id = src,
            source = src,
            citizenid = getCitizenId(src) or '',
            name = getCharName(src),
            group = group,
            label = label,
            level = level,
            canCalls = hasLevel(src, perms.calls or 'junior'),
            canGroups = hasLevel(src, perms.groups or 'junior'),
            canRetention = canRetention,
            canSpec = canSpec,
            canItems = canItems,
            canVehicles = canVehicles,
            canEconomy = canEconomy,
            canManagement = canManagement,
            unlimitedItems = hasUnlimitedItemSpawn(src),
            itemMaxAmount = getItemMaxAmount(src),
        },
        stats = getCachedPanelData('stats', getStats),
        dashboard = dashboardData,
        calls = getOpenCallsList(),
        groups = getCachedPanelData('groups', buildGroupsData),
        retention = canRetention and getCachedPanelData('retention', buildRetentionData) or { stats = {}, players = {} },
        economy = canEconomy and getCachedPanelData('economy', buildEconomyData) or { stats = {}, players = {}, organizations = {} },
        management = canManagement and getCachedPanelData('management', buildStaffManagementData) or { stats = {}, staff = {} },
        items = canItems and getCachedPanelData('items', getItemCategoriesPublic) or {},
        refreshSeconds = DomaniStaffPanel.RefreshSeconds or 15
    }

    TriggerClientEvent('domani_staffpanel:client:updatePanel', src, payload)
end

local function broadcastPanelData()
    invalidatePanelCache()
    for src, opened in pairs(StaffOpenPanels) do
        if opened and GetPlayerPing(src) > 0 then sendPanelData(src) end
    end
end

local function teleportToPlayer(staffSource, targetSource)
    staffSource = tonumber(staffSource)
    targetSource = tonumber(targetSource)
    if not staffSource or not targetSource or GetPlayerPing(targetSource) <= 0 then return false end

    if GetResourceState('domani_admin') == 'started' then
        if exports.domani_admin:IsStreamerLiveProtected(targetSource) then
            notify(staffSource, 'negado', 'Streamer em live — teleporte bloqueado.')
            return false
        end
    end

    local targetPed = GetPlayerPed(targetSource)
    local staffPed = GetPlayerPed(staffSource)

    if targetPed and targetPed ~= 0 and staffPed and staffPed ~= 0 then
        local coords = GetEntityCoords(targetPed)
        if coords then
            SetEntityCoords(staffPed, coords.x + 1.0, coords.y + 1.0, coords.z, false, false, false, false)
            return true
        end
    end

    TriggerClientEvent('domani_staffpanel:client:teleportToSource', staffSource, targetSource)
    return true
end

local function getSpectateStreamPayload(staffSource, targetSource)
    staffSource = tonumber(staffSource)
    targetSource = tonumber(targetSource)
    if not staffSource or not targetSource then return nil end

    local staffPed = GetPlayerPed(staffSource)
    local targetPed = GetPlayerPed(targetSource)
    if not staffPed or staffPed == 0 or not targetPed or targetPed == 0 then return nil end

    local staffCoords = GetEntityCoords(staffPed)
    local targetCoords = GetEntityCoords(targetPed)
    local maxDist = tonumber(DomaniStaffPanel.SpectateStreamDistance) or 280.0
    local margin = tonumber(DomaniStaffPanel.SpectateStreamMargin) or 20.0
    local streamDistance = math.max(25.0, maxDist - margin)

    local dx = staffCoords.x - targetCoords.x
    local dy = staffCoords.y - targetCoords.y
    local dz = staffCoords.z - targetCoords.z
    local len = math.sqrt(dx * dx + dy * dy + dz * dz)

    if len < 1.0 then
        dx, dy, dz = 1.0, 0.0, 0.0
        len = 1.0
    end

    local nx, ny, nz = dx / len, dy / len, dz / len

    return {
        targetId = targetSource,
        returnCoords = {
            x = staffCoords.x,
            y = staffCoords.y,
            z = staffCoords.z,
            heading = GetEntityHeading(staffPed),
        },
        streamDistance = streamDistance,
        streamDir = { x = nx, y = ny, z = nz },
        anchor = {
            x = targetCoords.x + nx * streamDistance,
            y = targetCoords.y + ny * streamDistance,
            z = targetCoords.z + nz * streamDistance,
        },
    }
end

local function beginStaffSpectate(staffSource, targetSource)
    staffSource = tonumber(staffSource)
    targetSource = tonumber(targetSource)
    if not staffSource or not targetSource or GetPlayerPing(targetSource) <= 0 then return false end

    if GetResourceState('domani_admin') == 'started' then
        local protected = exports.domani_admin:IsStreamerLiveProtected(targetSource)
        if protected then
            notify(staffSource, 'negado', 'Streamer em live — spectate bloqueado.')
            return false
        end
    end

    local payload = getSpectateStreamPayload(staffSource, targetSource)
    if not payload then return false end

    local staffPed = GetPlayerPed(staffSource)
    if not staffPed or staffPed == 0 then return false end

    SetEntityCoords(
        staffPed,
        payload.anchor.x,
        payload.anchor.y,
        payload.anchor.z,
        false, false, false, false
    )

    TriggerClientEvent('domani_staffpanel:client:runSpec', staffSource, payload)
    return true
end

local function openStaffPanel(src)
    if not isStaffActive(src) then
        notify(src, 'negado', 'Você não tem permissão para abrir o painel staff.')
        return
    end

    if not isStaffOptin(src) then
        notify(src, 'negado', 'Ative o /modostaff antes de abrir o painel.')
        return
    end

    StaffOpenPanels[src] = true
    TriggerClientEvent('domani_staffpanel:client:openPanel', src, { refreshSeconds = DomaniStaffPanel.RefreshSeconds or 15 })
    sendPanelData(src)
end

-----------------------------------------------------------------------------------------------------------------------------------------
-- EVENTOS
-----------------------------------------------------------------------------------------------------------------------------------------

RegisterCommand(DomaniStaffPanel.OpenCommand or 'dashboard', function(source)
    if source <= 0 then return end
    openStaffPanel(source)
end, false)

for _, command in ipairs(DomaniStaffPanel.OpenAliases or {}) do
    RegisterCommand(command, function(source)
        if source <= 0 then return end
        openStaffPanel(source)
    end, false)
end

RegisterNetEvent('domani_staffpanel:server:openPanel', function()
    local src = source
    if not guardPanelEvent(src, 'openPanel', 2) then return end
    if not isStaffActive(src) then
        logPanelExploit(src, 'openPanel sem cargo staff')
        return
    end
    openStaffPanel(src)
end)

RegisterNetEvent('domani_staffpanel:server:closePanel', function()
    StaffOpenPanels[source] = nil
end)

RegisterNetEvent('domani_staffpanel:server:requestRefresh', function()
    local src = source
    if not isStaffOptin(src) then
        StaffOpenPanels[src] = nil
        return
    end
    if not guardPanelEvent(src, 'refresh', DomaniStaffPanel.RefreshCooldownSeconds or 3) then return end
    if StaffOpenPanels[src] then sendPanelData(src) end
end)

RegisterNetEvent('domani_staffpanel:server:createCall', function(message)
    local src = source
    if not guardPanelEvent(src, 'createCall', 5) then return end

    local citizenid = getCitizenId(src)
    if not citizenid then return end

    local now = os.time()
    local callCd = math.max(10, tonumber(DomaniStaffPanel.StaffCallCooldownSeconds) or 30)
    if CallCooldowns[src] and (now - CallCooldowns[src]) < callCd then
        notify(src, 'negado', ('Aguarde %ss para abrir outro chamado.'):format(callCd - (now - CallCooldowns[src])))
        return
    end

    message = trim(tostring(message or '')):sub(1, 300)
    if message == '' then
        notify(src, 'negado', 'Descreva o motivo do chamado.')
        return
    end

    local preview = message
    local maxLen = tonumber(DomaniStaffPanel.NotifyPreviewLength) or 90
    if #preview > maxLen then preview = preview:sub(1, maxLen)..'...' end

    local dbId = dbInsert([[
        INSERT INTO domani_staff_calls_qbox (requester_source, requester_citizenid, requester_name, message, status)
        VALUES (?, ?, ?, ?, 'open')
    ]], { src, citizenid, getCharName(src), message })

    local callId = tonumber(dbId)
    if not callId then
        CallCounter = CallCounter + 1
        callId = CallCounter
    end
    CallCounter = math.max(CallCounter, callId)

    local call = {
        id = callId,
        db_id = callId,
        requester_source = src,
        requester_citizenid = citizenid,
        requester_name = getCharName(src),
        staff_source = nil,
        staff_citizenid = '',
        staff_name = nil,
        message = message,
        status = 'open',
        created_at = os.date('%d/%m/%Y %H:%M:%S'),
        accepted_at = nil
    }

    Calls[call.id] = call
    CallCooldowns[src] = now

    notify(src, 'sucesso', 'Seu chamado foi enviado para a staff. Aguarde atendimento.')

    local notifyMsg = ('Chamado Staff\n%s | ID %s\n%s'):format(call.requester_name, src, preview)
    for _, staff in ipairs(getOnlineStaffSources()) do
        notify(staff.source, 'aviso', notifyMsg, 15000)
    end

    sendWebhook('Novo chamado staff', ('**Solicitante:** %s (%s)\n**Source:** %s\n**Mensagem:** %s'):format(call.requester_name, citizenid, src, message))
    broadcastPanelData()
end)

local function findCall(callId)
    callId = tonumber(callId)
    if not callId then return nil end
    return Calls[callId]
end

RegisterNetEvent('domani_staffpanel:server:acceptCall', function(callId)
    local src = source
    if not guardPanelEvent(src, 'acceptCall', 2) then return end
    if not isStaffOptin(src) then notify(src, 'negado', 'Ative o /modostaff antes de atender chamados.'); return end
    if not hasLevel(src, (DomaniStaffPanel.Permissions or {}).acceptCall or 'junior') then
        logPanelExploit(src, 'acceptCall sem permissao')
        return
    end

    local call = findCall(callId)
    if not call then notify(src, 'negado', 'Chamado não encontrado.'); return end

    if call.status == 'accepted' then
        if call.staff_source == src then
            teleportToPlayer(src, call.requester_source)
            notify(src, 'sucesso', 'Você foi teleportado novamente até o chamado.')
        else
            notify(src, 'negado', 'Este chamado já foi aceito por outro staff.')
        end
        return
    end

    if call.status ~= 'open' then notify(src, 'negado', 'Este chamado não está aberto.'); return end
    if GetPlayerPing(call.requester_source) <= 0 then notify(src, 'negado', 'O solicitante está offline.'); return end

    call.status = 'accepted'
    call.staff_source = src
    call.staff_citizenid = getCitizenId(src) or ''
    call.staff_name = getCharName(src)
    call.accepted_at = os.date('%d/%m/%Y %H:%M:%S')

    dbExecute([[
        UPDATE domani_staff_calls_qbox
        SET staff_source = ?, staff_citizenid = ?, staff_name = ?, status = 'accepted', accepted_at = NOW()
        WHERE id = ?
    ]], { call.staff_source, call.staff_citizenid, call.staff_name, call.db_id or 0 })

    teleportToPlayer(src, call.requester_source)
    notify(src, 'sucesso', ('Você aceitou o chamado #%s e foi teleportado até o solicitante.'):format(call.id))
    notify(call.requester_source, 'aviso', ('O staff %s aceitou seu chamado.'):format(call.staff_name))

    sendWebhook('Chamado aceito', ('**Chamado:** #%s\n**Staff:** %s (%s)\n**Solicitante:** %s (%s)'):format(call.id, call.staff_name, call.staff_citizenid, call.requester_name, call.requester_citizenid))
    broadcastPanelData()
end)

RegisterNetEvent('domani_staffpanel:server:tpCall', function(callId)
    local src = source
    if not guardPanelEvent(src, 'tpCall', 2) then return end
    if not isStaffOptin(src) then notify(src, 'negado', 'Ative o /modostaff antes de usar o painel.'); return end
    if not hasLevel(src, (DomaniStaffPanel.Permissions or {}).teleportToPlayer or 'junior') then
        logPanelExploit(src, 'tpCall sem permissao')
        return
    end

    local call = findCall(callId)
    if not call then notify(src, 'negado', 'Chamado não encontrado.'); return end
    if GetPlayerPing(call.requester_source) <= 0 then notify(src, 'negado', 'O solicitante está offline.'); return end

    if teleportToPlayer(src, call.requester_source) then
        notify(src, 'sucesso', ('Você foi teleportado até o chamado #%s.'):format(call.id))
    else
        notify(src, 'negado', 'Não foi possível teleportar até o chamado.')
    end
end)

RegisterNetEvent('domani_staffpanel:server:finishCall', function(callId)
    local src = source
    if not guardPanelEvent(src, 'finishCall', 2) then return end
    if not isStaffOptin(src) then notify(src, 'negado', 'Ative o /modostaff antes de usar o painel.'); return end
    local call = findCall(callId)
    if not call then notify(src, 'negado', 'Chamado não encontrado.'); return end

    if call.status ~= 'accepted' then
        notify(src, 'negado', 'Este chamado não está em atendimento.')
        return
    end

    local canFinish = call.staff_source == src or hasLevel(src, (DomaniStaffPanel.Permissions or {}).finalizeAnyCall or 'master')
    if not canFinish then
        notify(src, 'negado', 'Somente quem aceitou o chamado ou Master+ pode finalizar.')
        return
    end

    call.status = 'finished'
    call.finished_at = os.date('%d/%m/%Y %H:%M:%S')

    dbExecute("UPDATE domani_staff_calls_qbox SET status = 'finished', finished_at = NOW() WHERE id = ?", { call.db_id or 0 })

    if call.requester_source and GetPlayerPing(call.requester_source) > 0 then
        PendingReviews[call.requester_source] = {
            call_id = call.id,
            db_id = call.db_id,
            requester_citizenid = call.requester_citizenid,
            staff_citizenid = call.staff_citizenid,
            staff_name = call.staff_name
        }

        TriggerClientEvent('domani_staffpanel:client:openReview', call.requester_source, {
            callId = call.id,
            staffName = call.staff_name or 'Staff Domani'
        })
    end

    notify(src, 'sucesso', ('Chamado #%s finalizado.'):format(call.id))
    sendWebhook('Chamado finalizado', ('**Chamado:** #%s\n**Finalizado por:** %s\n**Staff responsável:** %s (%s)'):format(call.id, getCharName(src), tostring(call.staff_name), tostring(call.staff_citizenid)))
    broadcastPanelData()
end)

RegisterNetEvent('domani_staffpanel:server:submitReview', function(staffScore, cityScore)
    local src = source
    local review = PendingReviews[src]
    if not review then return end

    staffScore = math.max(0, math.min(10, tonumber(staffScore) or 0))
    cityScore = math.max(0, math.min(10, tonumber(cityScore) or 0))

    dbInsert([[
        INSERT INTO domani_staff_call_reviews_qbox (call_id, requester_citizenid, staff_citizenid, staff_score, city_score)
        VALUES (?, ?, ?, ?, ?)
    ]], { review.db_id or review.call_id, review.requester_citizenid, review.staff_citizenid, staffScore, cityScore })

    notify(src, 'sucesso', 'Obrigado pela avaliação.')
    sendWebhook('Avaliação recebida', ('**Chamado:** #%s\n**Staff:** %s\n**Nota staff:** %s\n**Nota cidade:** %s'):format(review.call_id, review.staff_citizenid, staffScore, cityScore))
    PendingReviews[src] = nil
end)

RegisterNetEvent('domani_staffpanel:server:requestSpec', function(targetId)
    local src = source
    if not guardPanelEvent(src, 'requestSpec', 2) then return end
    if not isStaffOptin(src) then notify(src, 'negado', 'Ative o /modostaff antes de usar o painel.'); return end
    if not hasLevel(src, (DomaniStaffPanel.Permissions or {}).spectate or 'senior') then
        logPanelExploit(src, 'requestSpec sem permissao')
        return
    end

    targetId = tonumber(targetId)
    if not targetId or GetPlayerPing(targetId) <= 0 then
        notify(src, 'negado', 'Player offline ou ID inválido.')
        return
    end

    if not beginStaffSpectate(src, targetId) then
        notify(src, 'negado', 'Não foi possível iniciar o spectate.')
    end
end)

RegisterNetEvent('domani_staffpanel:server:groupTp', function(targetId)
    local src = source
    if not guardPanelEvent(src, 'groupTp', 2) then return end
    if not isStaffOptin(src) then notify(src, 'negado', 'Ative o /modostaff antes de usar o painel.'); return end
    if not hasLevel(src, (DomaniStaffPanel.Permissions or {}).teleportToPlayer or 'junior') then
        logPanelExploit(src, 'groupTp sem permissao')
        return
    end

    targetId = tonumber(targetId)
    if not targetId or GetPlayerPing(targetId) <= 0 then
        notify(src, 'negado', 'Player offline ou ID inválido.')
        return
    end

    if teleportToPlayer(src, targetId) then
        notify(src, 'sucesso', ('Você foi teleportado até o ID %s.'):format(targetId))
    else
        notify(src, 'negado', 'Não foi possível teleportar até o player.')
    end
end)

RegisterNetEvent('domani_staffpanel:server:groupSpec', function(targetId)
    local src = source
    if not guardPanelEvent(src, 'groupSpec', 2) then return end
    if not isStaffOptin(src) then notify(src, 'negado', 'Ative o /modostaff antes de usar o painel.'); return end
    if not hasLevel(src, (DomaniStaffPanel.Permissions or {}).spectate or 'senior') then
        logPanelExploit(src, 'groupSpec sem permissao')
        return
    end

    targetId = tonumber(targetId)
    if not targetId or GetPlayerPing(targetId) <= 0 then
        notify(src, 'negado', 'Player offline ou ID inválido.')
        return
    end

    if not beginStaffSpectate(src, targetId) then
        notify(src, 'negado', 'Não foi possível iniciar o spectate.')
    end
end)

RegisterNetEvent('domani_staffpanel:server:giveItemToPlayer', function(targetId, itemName, amount)
    local src = source
    if not guardPanelEvent(src, 'giveItem', 2) then return end
    if not canUseItemsPanel(src) then
        logPanelExploit(src, 'giveItem sem permissao', { item = itemName, amount = amount })
        return
    end
    giveItemToPlayer(src, targetId, itemName, amount)
end)

RegisterNetEvent('domani_staffpanel:server:openPlayerInventory', function(targetId)
    local src = source
    if not guardPanelEvent(src, 'openInventory', 2) then return end
    if not canUseItemsPanel(src) then
        logPanelExploit(src, 'openInventory sem permissao', { target = targetId })
        return
    end
    openPlayerInventory(src, targetId)
end)

RegisterNetEvent('domani_staffpanel:server:requestVehicles', function()
    local src = source
    if not guardPanelEvent(src, 'requestVehicles', 2) then return end
    if not canUseVehiclesPanel(src) then
        logPanelExploit(src, 'requestVehicles sem permissao')
        return
    end
    if not isStaffOptin(src) then return end
    sendVehicleCatalog(src)
end)

RegisterNetEvent('domani_staffpanel:server:executeOpenInventory', function(targetId)
    local src = source
    if not guardPanelEvent(src, 'executeOpenInventory', 2) then return end
    executeOpenPlayerInventory(src, targetId)
end)

AddEventHandler('playerDropped', function()
    local src = source
    StaffOpenPanels[src] = nil
    PendingReviews[src] = nil
    InventorySessions[src] = nil
    RefreshCooldowns[src] = nil
    CallCooldowns[src] = nil
    closeSession(src)
end)

AddEventHandler('ox_inventory:closedInventory', function(playerId)
    InventorySessions[playerId] = nil
end)

AddEventHandler('QBCore:Server:PlayerLoaded', function(player)
    local src = player and player.PlayerData and player.PlayerData.source
    if src then ensureSession(src) end
end)

AddEventHandler('QBCore:Server:OnPlayerLoaded', function()
    ensureSession(source)
end)

AddEventHandler('QBCore:Server:OnPlayerUnload', function(src)
    closeSession(src or source)
end)

CreateThread(function()
    Wait(1500)
    ensureTables()
    loadCallsFromDatabase()
    recordDashboardSnapshot()
    for _, src in ipairs(GetPlayers()) do ensureSession(tonumber(src)) end

    local snapshotMinutes = tonumber(DomaniStaffPanel.DashboardSnapshotMinutes) or 15
    CreateThread(function()
        while true do
            Wait(math.max(1, snapshotMinutes) * 60 * 1000)
            recordDashboardSnapshot()
        end
    end)

    if GetResourceState('ox_inventory') == 'started' then
        local inventoryHook = setmetatable({}, {
            __call = function(_, payload)
                local session = InventorySessions[payload.source]
                if not session then return end

                local itemName = payload.fromSlot and payload.fromSlot.name or 'desconhecido'
                local count = payload.count or 0
                sendActionWebhook(
                    'Inventário alterado via Painel Staff',
                    payload.source,
                    session.targetId,
                    ('Moveu %sx %s | De: %s | Para: %s'):format(
                        count,
                        itemName,
                        tostring(payload.fromInventory or '-'),
                        tostring(payload.toInventory or '-')
                    )
                )
            end
        })

        exports.ox_inventory:registerHook('swapItems', inventoryHook)
    end

    print('[DOMANI STAFFPANEL] Versão Qbox carregada. Comando: /'..(DomaniStaffPanel.OpenCommand or 'dashboard'))
end)

exports('GetCitySeconds', getCitySeconds)
