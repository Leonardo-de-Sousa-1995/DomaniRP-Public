-- CitizenID fixo numerico — Domani RP
CREATE TABLE IF NOT EXISTS domani_citizenid_counter (
    id TINYINT NOT NULL PRIMARY KEY DEFAULT 1,
    next_id INT NOT NULL DEFAULT 1000
);

CREATE TABLE IF NOT EXISTS domani_citizenid_changes (
    id INT AUTO_INCREMENT PRIMARY KEY,
    old_citizenid VARCHAR(64) NOT NULL,
    new_citizenid VARCHAR(64) NOT NULL,
    target_name VARCHAR(128) DEFAULT '',
    staff_citizenid VARCHAR(64) DEFAULT '',
    staff_name VARCHAR(128) DEFAULT '',
    motive TEXT NOT NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_old (old_citizenid),
    INDEX idx_new (new_citizenid)
);
