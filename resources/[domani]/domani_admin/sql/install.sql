CREATE TABLE IF NOT EXISTS domani_admin_advs (
    id INT AUTO_INCREMENT PRIMARY KEY,
    target_citizenid VARCHAR(64) NOT NULL,
    target_name VARCHAR(128) DEFAULT '',
    staff_citizenid VARCHAR(64) DEFAULT '',
    staff_name VARCHAR(128) DEFAULT '',
    adv_type VARCHAR(64) DEFAULT '',
    minutes INT NOT NULL DEFAULT 0,
    observation TEXT,
    reason TEXT NOT NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_target (target_citizenid)
);

CREATE TABLE IF NOT EXISTS domani_admin_prison_sentences (
    id INT AUTO_INCREMENT PRIMARY KEY,
    citizenid VARCHAR(64) NOT NULL,
    target_name VARCHAR(128) DEFAULT '',
    adv_type VARCHAR(64) NOT NULL,
    adv_label VARCHAR(128) DEFAULT '',
    observation TEXT NOT NULL,
    total_minutes INT NOT NULL DEFAULT 0,
    sentence_end INT NOT NULL,
    staff_citizenid VARCHAR(64) DEFAULT '',
    staff_name VARCHAR(128) DEFAULT '',
    saved_appearance LONGTEXT,
    active TINYINT(1) NOT NULL DEFAULT 1,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    UNIQUE KEY uk_citizenid (citizenid),
    INDEX idx_active_end (active, sentence_end)
);

CREATE TABLE IF NOT EXISTS domani_admin_bans (
    id INT AUTO_INCREMENT PRIMARY KEY,
    target_name VARCHAR(128) DEFAULT '',
    target_citizenid VARCHAR(64) DEFAULT '',
    target_license VARCHAR(128) DEFAULT '',
    target_discord VARCHAR(64) DEFAULT '',
    staff_citizenid VARCHAR(64) DEFAULT '',
    staff_name VARCHAR(128) DEFAULT '',
    ban_type VARCHAR(64) NOT NULL,
    ban_label VARCHAR(128) DEFAULT '',
    observation TEXT NOT NULL,
    reason TEXT NOT NULL,
    expire INT NOT NULL,
    duration_label VARCHAR(64) DEFAULT '',
    active TINYINT(1) NOT NULL DEFAULT 1,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    removed_at DATETIME NULL,
    removed_by VARCHAR(128) DEFAULT '',
    remove_reason TEXT,
    INDEX idx_target_citizen (target_citizenid),
    INDEX idx_target_license (target_license),
    INDEX idx_active (active)
);

CREATE TABLE IF NOT EXISTS domani_suspects (
    id INT AUTO_INCREMENT PRIMARY KEY,
    source INT NOT NULL DEFAULT 0,
    citizenid VARCHAR(64) DEFAULT '',
    name VARCHAR(128) DEFAULT '',
    discord VARCHAR(80) DEFAULT '',
    action_label VARCHAR(255) NOT NULL,
    job_label VARCHAR(80) DEFAULT '',
    gang_label VARCHAR(80) DEFAULT '',
    staff_label VARCHAR(40) DEFAULT 'NÃO',
    banned TINYINT(1) NOT NULL DEFAULT 0,
    details LONGTEXT,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_source (source),
    INDEX idx_citizenid (citizenid),
    INDEX idx_created (created_at)
);
